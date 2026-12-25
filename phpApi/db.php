<?php
mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);
header('Content-Type: application/json');
header('Cache-Control: no-store');
header('X-Content-Type-Options: nosniff');

// Cross-origin calls are allowed only from this computer (flutter run -d chrome).
// The hosted web app is on the same origin and needs no CORS header.
$origin = $_SERVER['HTTP_ORIGIN'] ?? '';
if (preg_match('#^https?://(localhost|127\.0\.0\.1)(:\d+)?$#', $origin)) {
    header("Access-Control-Allow-Origin: $origin");
    header('Access-Control-Allow-Methods: POST, OPTIONS');
    header('Access-Control-Allow-Headers: Content-Type');
}

function reply($data)
{
    echo json_encode($data);
    exit;
}

function fail($code, $message)
{
    http_response_code($code);
    reply(['status' => false, 'message' => $message]);
}

// Details go to the server log, not to the user
set_exception_handler(function ($e) {
    error_log($e->getMessage());
    fail(500, 'Request failed');
});

if (!is_file(__DIR__ . '/config.php'))
    fail(503, 'Server not set up: run tools/setup.php');
$config = require __DIR__ . '/config.php';

// HTTPS is required from other devices. Plain HTTP works only on this computer.
$https = !empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off';
$local = in_array($_SERVER['REMOTE_ADDR'] ?? '', ['127.0.0.1', '::1'], true);
if (!$https && !$local && !$config['allow_http'])
    fail(403, 'HTTPS is required');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS')
    exit;
if ($_SERVER['REQUEST_METHOD'] !== 'POST')
    fail(405, 'POST required');

try {
    $conn = new mysqli($config['db_host'], $config['db_user'], $config['db_pass'],
        $config['db_name'], $config['db_port']);
} catch (mysqli_sql_exception $e) {
    error_log($e->getMessage());
    fail(503, 'Database not reachable');
}
$conn->set_charset('utf8mb4');
