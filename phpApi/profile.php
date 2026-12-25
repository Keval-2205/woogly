<?php
require 'db.php';
require __DIR__ . '/auth.php';
$me = requireUser($conn);
$id = (int) ($_POST['id'] ?? 0);
$action = $_POST['action'] ?? 'view';
if ($id < 1)
    reply(['status' => false, 'message' => 'Invalid user']);
if ($action === 'update') {
    $name = trim($_POST['name'] ?? '');
    $city = trim($_POST['city'] ?? '');
    if (!$name || strlen($name) > 100 || strlen($city) > 100)
        reply(['status' => false, 'message' => 'Invalid name or city']);
    $s = $conn->prepare('UPDATE users SET name=?,city=? WHERE id=?');
    $s->bind_param('ssi', $name, $city, $id);
    $s->execute();
    reply(['status' => true, 'message' => 'Profile updated']);
}
if ($action === 'deactivate') {
    if ($id === $me)
        reply(['status' => false, 'message' => 'You cannot deactivate yourself']);
    $s = $conn->prepare("UPDATE users SET status='inactive' WHERE id=?");
    $s->bind_param('i', $id);
    $s->execute();
    revokeUser($conn, $id);
    reply(['status' => true, 'message' => 'User deactivated']);
}
if ($action !== 'view')
    reply(['status' => false, 'message' => 'Invalid action']);
$s = $conn->prepare('SELECT id,name,email,mobile,city,status,created_at,gender,dob,country FROM users WHERE id=?');
$s->bind_param('i', $id);
$s->execute();
$u = $s->get_result()->fetch_assoc();
if (!$u)
    reply(['status' => false, 'message' => 'User not found']);
$s = $conn->prepare('SELECT attempted_at,success FROM login_history WHERE user_id=? ORDER BY attempted_at DESC,id DESC LIMIT 10');
$s->bind_param('i', $id);
$s->execute();
reply(['status' => true, 'user' => $u, 'history' => $s->get_result()->fetch_all(MYSQLI_ASSOC)]);
