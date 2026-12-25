<?php
// Record counts for the directory header. Counts only, no rows are sent to the app.
require __DIR__ . '/db.php';
require __DIR__ . '/auth.php';
$me = requireUser($conn);
$city = trim($_POST['city'] ?? '');
$status = $_POST['status'] ?? '';
if (strlen($city) > 100 || !in_array($status, ['', 'active', 'inactive'], true))
    reply(['status' => false, 'message' => 'Invalid filter']);

$total = $active = $inactive = 0;
foreach ($conn->query('SELECT status, COUNT(*) n FROM users GROUP BY status') as $r) {
    $total += $r['n'];
    if ($r['status'] === 'active') $active = (int) $r['n'];
    else $inactive = (int) $r['n'];
}
$logins = (int) $conn->query('SELECT COUNT(*) c FROM login_history')->fetch_assoc()['c'];

// How many users match the city / status filter
$matching = null;
if ($city !== '' || $status !== '') {
    $where = [];
    $args = [];
    if ($city !== '') { $where[] = 'city = ?'; $args[] = $city; }
    if ($status !== '') { $where[] = 'status = ?'; $args[] = $status; }
    $s = $conn->prepare('SELECT COUNT(*) c FROM users WHERE ' . implode(' AND ', $where));
    $s->bind_param(str_repeat('s', count($args)), ...$args);
    $s->execute();
    $matching = (int) $s->get_result()->fetch_assoc()['c'];
}
reply(['status' => true, 'total' => $total, 'active' => $active, 'inactive' => $inactive,
       'logins' => $logins, 'matching' => $matching]);
