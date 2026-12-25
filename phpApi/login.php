<?php
require 'db.php';
require 'auth.php';
$email = strtolower(trim($_POST['email'] ?? ''));
$password = $_POST['password'] ?? '';
if (!$email || strlen($email) > 191)
    reply(['status' => false, 'message' => 'Email required']);
$conn->begin_transaction();
$s = $conn->prepare('SELECT id,name,email,password,status,locked_until, (locked_until > NOW()) AS locked FROM users WHERE email=? FOR UPDATE');
$s->bind_param('s', $email);
$s->execute();
$u = $s->get_result()->fetch_assoc();
$id = $u ? (int) $u['id'] : null;
$ok = false;
$message = 'Invalid email or password';
if ($u) {
    if ($u['status'] !== 'active')
        $message = 'Account deactivated';
    elseif ($u['locked'])
        $message = 'Account temporarily blocked. Try again later.';
    else {
        $ok = password_verify($password, $u['password']);
        if ($ok)
            $message = 'Login successful';
    }
}
if ($u && !$ok && $u['status'] === 'active' && !$u['locked']) {
    // Exclude attempts before the last completed lockout window.
    $s = $conn->prepare('SELECT COUNT(*) n FROM login_history WHERE user_id=? AND success=0 AND attempted_at > NOW()-INTERVAL 15 MINUTE AND attempted_at > COALESCE(?,\'1970-01-01\') AND id > COALESCE((SELECT MAX(id) FROM login_history WHERE user_id=? AND success=1),0)');
    $until = $u['locked_until'];
    $s->bind_param('isi', $id, $until, $id);
    $s->execute();
    $n = (int) $s->get_result()->fetch_assoc()['n'];
    if ($n >= 4) {
        $s = $conn->prepare('UPDATE users SET locked_until=NOW()+INTERVAL 15 MINUTE WHERE id=?');
        $s->bind_param('i', $id);
        $s->execute();
        $message = 'Account blocked for 15 minutes';
    }
}
$success = $ok ? 1 : 0;
$s = $conn->prepare('INSERT INTO login_history(user_id,attempted_email,success) VALUES(?,?,?)');
$s->bind_param('isi', $id, $email, $success);
$s->execute();
$conn->commit();
reply(['status' => $ok, 'message' => $message, 'token' => $ok ? makeToken($conn, $id) : null, 'user' => $ok ? ['id' => $id, 'name' => $u['name'], 'email' => $u['email']] : null]);
