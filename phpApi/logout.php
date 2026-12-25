<?php
require __DIR__ . '/db.php';
require __DIR__ . '/auth.php';
$hash = tokenHash();
$s = $conn->prepare('DELETE FROM api_tokens WHERE token_hash = ?');
$s->bind_param('s', $hash);
$s->execute();
reply(['status' => true, 'message' => 'Logged out']);
