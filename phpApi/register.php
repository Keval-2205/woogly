<?php
require_once __DIR__ . '/db.php';
$name = trim($_POST['name'] ?? '');
$email = strtolower(trim($_POST['email'] ?? ''));
$contact = trim($_POST['contact'] ?? '');
$password = $_POST['password'] ?? '';
$gender = trim($_POST['gender'] ?? '');
$dob = trim($_POST['dob'] ?? '');
$city = trim($_POST['city'] ?? '');
$country = substr(trim($_POST['country'] ?? 'India'), 0, 60);
if (!$name || strlen($name) > 100 || !filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($email) > 191 || !preg_match('/^[0-9]{10}$/', $contact) || strlen($password) < 8 || !in_array($gender, ['male', 'female', 'other'], true) || !$dob || $city === '' || strlen($city) > 100)
    reply(['status' => false, 'message' => 'Check all required fields']);
$d = DateTime::createFromFormat('!Y-m-d', $dob);
if (!$d || $d->format('Y-m-d') !== $dob)
    reply(['status' => false, 'message' => 'Use YYYY-MM-DD for date of birth']);
$hash = password_hash($password, PASSWORD_DEFAULT);
try {
    $s = $conn->prepare('INSERT INTO users(name,email,mobile,gender,dob,country,password,city) VALUES(?,?,?,?,?,?,?,?)');
    $s->bind_param('ssssssss', $name, $email, $contact, $gender, $dob, $country, $hash, $city);
    $s->execute();
} catch (mysqli_sql_exception $e) {
    if ($e->getCode() == 1062)
        reply(['status' => false, 'message' => str_contains($e->getMessage(), 'uq_mobile') ? 'Mobile already registered' : 'Email already registered']);
    throw $e;
}
reply(['status' => true, 'message' => 'Registration successful']);
