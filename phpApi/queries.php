<?php
// The directory query. tools/benchmark.php measures this same function.
// Returns [sql, bind types, values]. All user input is bound, never concatenated.
function userListQuery($after, $q, $city, $status, $table = 'users')
{
    $where = 'id > ?';
    $types = 'i';
    $args = [$after];
    if ($city !== '') {
        $where .= ' AND city = ?';
        $types .= 's';
        $args[] = $city;
    }
    if ($status !== '') {
        $where .= ' AND status = ?';
        $types .= 's';
        $args[] = $status;
    }
    $cols = 'id,name,email,mobile,city,status,created_at';

    if ($q === '') {
        // Keyset pagination: jump straight to the last seen id, no OFFSET
        return ["SELECT $cols FROM $table WHERE $where ORDER BY id LIMIT 25", $types, $args];
    }

    // "Starts with". Escape LIKE wildcards so % and _ are searched literally.
    $prefix = strtr($q, ['=' => '==', '%' => '=%', '_' => '=_']) . '%';

    // One query per column so each can use its own index (OR across columns often cannot)
    $parts = [];
    $allTypes = '';
    $allArgs = [];
    foreach (['name', 'email', 'mobile'] as $col) {
        $parts[] = "(SELECT id FROM $table WHERE $col LIKE ? ESCAPE '=' AND $where ORDER BY id LIMIT 25)";
        $allTypes .= 's' . $types;
        array_push($allArgs, $prefix, ...$args);
    }
    $sql = "SELECT u.id,u.name,u.email,u.mobile,u.city,u.status,u.created_at
            FROM (" . implode(' UNION ', $parts) . " ORDER BY id LIMIT 25) t
            JOIN $table u ON u.id = t.id ORDER BY u.id";
    return [$sql, $allTypes, $allArgs];
}
