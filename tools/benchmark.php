<?php
// Run from the project folder:  php tools/benchmark.php
// "Before" = copies of the tables with only the primary key. "After" = real tables.
require __DIR__ . '/../phpApi/queries.php';
mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);
$db = new mysqli('127.0.0.1', 'root', getenv('DB_ROOT_PASS') ?: '', 'woogly_app', 3306);

echo "Building unindexed copies...\n";
foreach (['users_before', 'history_before'] as $t) $db->query("DROP TABLE IF EXISTS $t");
$db->query('CREATE TABLE users_before LIKE users');
$db->query('ALTER TABLE users_before DROP INDEX uq_email, DROP INDEX uq_mobile, DROP INDEX idx_name, DROP INDEX idx_city_status');
$db->query('INSERT INTO users_before SELECT * FROM users');
$db->query('CREATE TABLE history_before LIKE login_history');
$db->query('ALTER TABLE history_before DROP INDEX idx_user_time');
$db->query('INSERT INTO history_before SELECT * FROM login_history');
$db->query('ANALYZE TABLE users_before, history_before')->free();

// Put bound values into the SQL so it can be shown and EXPLAINed
function fill($db, $parts)
{
    [$sql, , $args] = $parts;
    foreach ($args as $a) {
        $v = is_int($a) ? (string) $a : "'" . $db->real_escape_string($a) . "'";
        $sql = substr_replace($sql, $v, strpos($sql, '?'), 1);
    }
    return $sql;
}
function handlerReads($db)
{
    $n = 0;
    foreach ($db->query("SHOW SESSION STATUS LIKE 'Handler_read%'")->fetch_all() as $r) $n += $r[1];
    return $n;
}
function measure($db, $sql)
{
    $db->query($sql)->fetch_all();   // warm up
    $ms = [];
    for ($i = 0; $i < 5; $i++) {
        $t = hrtime(true);
        $db->query($sql)->fetch_all();
        $ms[] = (hrtime(true) - $t) / 1e6;
    }
    sort($ms);
    $a = handlerReads($db);
    $b = handlerReads($db);          // cost of asking for the counter itself
    $db->query($sql)->fetch_all();
    $c = handlerReads($db);
    $keys = [];
    $plan = '';
    foreach ($db->query("ANALYZE $sql")->fetch_all(MYSQLI_ASSOC) as $r) {
        if ($r['key']) $keys[$r['key']] = true;
        $plan .= implode(' | ', array_map(fn($k, $v) => "$k=" . ($v ?? 'NULL'), array_keys($r), $r)) . "\n";
    }
    return ['ms' => $ms[2], 'rows' => max(0, ($c - $b) - ($b - $a)), 'key' => implode(', ', array_keys($keys)) ?: 'none', 'plan' => $plan];
}

$email = 'test250000@example.test';
$login = fn($t) => "SELECT id,password,status,locked_until FROM $t WHERE email='$email'";
$last = fn($t) => "SELECT attempted_at,success FROM $t WHERE user_id=5 ORDER BY attempted_at DESC,id DESC LIMIT 10";
$list = fn($t, $after = 0, $q = '', $city = '', $st = '') => fill($db, userListQuery($after, $q, $city, $st, $t));

$tests = [
    'Login (find user by email)' => [$login('users_before'), $login('users')],
    'User list, first load' => [$list('users_before'), $list('users')],
    'User list, at about 2,50,000' => [
        'SELECT id,name,email,mobile,city,status,created_at FROM users_before ORDER BY id LIMIT 25 OFFSET 250000',
        $list('users', 250000)],
    'Search by name prefix (ra)' => [$list('users_before', 0, 'ra'), $list('users', 0, 'ra')],
    'Search with no match (zzz)' => [$list('users_before', 0, 'zzz'), $list('users', 0, 'zzz')],
    'Search broad prefix (test)' => [$list('users_before', 0, 'test'), $list('users', 0, 'test')],
    'Filter city + status' => [$list('users_before', 0, '', 'Surat', 'inactive'), $list('users', 0, '', 'Surat', 'inactive')],
    'Last 10 login attempts' => [$last('history_before'), $last('login_history')],
];

$table = "| Operation | Time before | Time after | Rows examined (before -> after) | Index used |\n|---|---|---|---|---|\n";
$detail = '';
foreach ($tests as $name => [$before, $after]) {
    echo "$name...\n";
    $x = measure($db, $before);
    $y = measure($db, $after);
    $table .= sprintf("| %s | %.2f ms | %.2f ms | %d -> %d | %s |\n", $name, $x['ms'], $y['ms'], $x['rows'], $y['rows'], $y['key']);
    $detail .= "\n### $name\n```sql\n$after;\n```\nBefore:\n```\n{$x['plan']}```\nAfter:\n```\n{$y['plan']}```\n";
}

$like = "\n## Starts with vs contains (name, COUNT of all matches)\n\n| Pattern | Time | Rows examined |\n|---|---|---|\n";
foreach (["ra%", "%ra%"] as $p) {
    $r = measure($db, "SELECT COUNT(*) FROM users WHERE name LIKE '$p'");
    $like .= sprintf("| '%s' | %.2f ms | %d |\n", $p, $r['ms'], $r['rows']);
}
$count = fn($t) => $db->query("SELECT COUNT(*) FROM $t")->fetch_row()[0];
$machine = php_uname('s') . ' ' . php_uname('r') . ' (' . php_uname('m') . ')';
$head = "# Performance\n\nMeasured on: $machine, " . date('Y-m-d H:i') . ". MariaDB {$db->server_info}.\n"
    . "users: {$count('users')}, login_history: {$count('login_history')}. Median of 5 runs, warm cache, timed from PHP.\n\n"
    . "**Before** = the same data with only the primary key (the deep list also uses OFFSET). **After** = the indexes in sql/schema.sql and keyset pagination.\n"
    . "Rows examined = change in MariaDB's Handler_read counters.\n\n";
$notes = <<<'MD'

## What changed and why
- **Login:** unique index on email. One index lookup instead of a full table scan.
- **User list, first load:** no real change. The primary key already reads just 25 rows.
- **Deep list:** keyset pagination (`id > last_id`) replaces OFFSET, which reads and throws away every skipped row.
- **Search:** one indexed query per column (name, email, mobile) joined with UNION, instead of scanning all rows.
  For a common prefix MariaDB may walk the primary key and stop after 25 matches, which is why PRIMARY appears.
- **City + status:** composite index (city, status). InnoDB appends the primary key, so results are already in id order.
- **Last 10 attempts:** index (user_id, attempted_at) finds the user's rows already sorted by time.
- **Cost of indexes:** they use disk space and make inserts a little slower.

## SELECT COUNT(*) screenshots
Add here: a screenshot of `SELECT COUNT(*) FROM users;` and `SELECT COUNT(*) FROM login_history;`
MD;
file_put_contents('PERFORMANCE.md', $head . $table . $notes . "\n" . $like . "\n## ANALYZE output\n" . $detail);
foreach (['users_before', 'history_before'] as $t) $db->query("DROP TABLE $t");
echo "\n$table$like\nWritten to PERFORMANCE.md\n";
