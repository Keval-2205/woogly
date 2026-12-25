<?php
// Random session tokens stored (hashed) in the database, so they can be cancelled.

function tokenHash()
{
    return hash('sha256', (string) ($_POST['token'] ?? ''));
}

function makeToken($conn, $userId)
{
    $token = bin2hex(random_bytes(32));
    $hash = hash('sha256', $token);
    $s = $conn->prepare('INSERT INTO api_tokens (token_hash,user_id,expires_at) VALUES (?,?,NOW() + INTERVAL 8 HOUR)');
    $s->bind_param('si', $hash, $userId);
    $s->execute();
    return $token;
}

// Ends every session of one user (used on deactivation)
function revokeUser($conn, $userId)
{
    $s = $conn->prepare('DELETE FROM api_tokens WHERE user_id = ?');
    $s->bind_param('i', $userId);
    $s->execute();
}

// Returns the logged-in user's id, or stops the request with 401
function requireUser($conn)
{
    $hash = tokenHash();
    $s = $conn->prepare("SELECT u.id FROM api_tokens t JOIN users u ON u.id = t.user_id
        WHERE t.token_hash = ? AND t.expires_at > NOW() AND u.status = 'active'");
    $s->bind_param('s', $hash);
    $s->execute();
    $row = $s->get_result()->fetch_assoc();
    if (!$row)
        fail(401, 'Please log in again');
    return (int) $row['id'];
}
