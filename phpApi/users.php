<?php
require __DIR__ . '/db.php';
require __DIR__ . '/auth.php';
$me = requireUser($conn);
require __DIR__ . '/queries.php';
$after = max(0, (int) ($_POST['after'] ?? 0));
$q = trim($_POST['q'] ?? '');
$city = trim($_POST['city'] ?? '');
$status = $_POST['status'] ?? '';
if (strlen($q) > 191 || strlen($city) > 100 || !in_array($status, ['', 'active', 'inactive'], true))
    reply(['status' => false, 'message' => 'Invalid filter']);
[$sql, $types, $args] = userListQuery($after, $q, $city, $status);
$s = $conn->prepare($sql);
$s->bind_param($types, ...$args);
$s->execute();
reply(['status' => true, 'users' => $s->get_result()->fetch_all(MYSQLI_ASSOC)]);
