<?php
// Creates 500,000 users and 1,000,200 login history rows.
// Run from the project folder:  C:\xampp\php\php.exe tools/generate.php
// WARNING: deletes and recreates the woogly_app database.

const USERS = 500000;
const HISTORY = 1000000;
const BATCH = 5000;     // rows per INSERT: far faster than one row at a time

set_time_limit(0);
mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);
$start = microtime(true);
$db = new mysqli('127.0.0.1', 'root', getenv('DB_ROOT_PASS') ?: '', '', 3306);
$db->set_charset('utf8mb4');

// 1. Create the database, tables and indexes from schema.sql
$db->multi_query(file_get_contents(__DIR__ . '/../sql/schema.sql'));
do {
    if ($r = $db->store_result()) $r->free();
} while ($db->more_results() && $db->next_result());
$db->select_db('woogly_app');

$first = ['Aarav','Aditi','Akash','Amit','Anjali','Arjun','Deepa','Dev','Divya','Gaurav',
    'Isha','Karan','Kavya','Keval','Meera','Mohit','Neha','Nikhil','Pooja','Priya',
    'Rahul','Raj','Ramesh','Ravi','Riya','Rohan','Sanjay','Sneha','Tanvi','Vikram'];
$last = ['Patel','Shah','Rana','Mehta','Joshi','Sharma','Verma','Desai','Nair','Iyer',
    'Reddy','Singh','Gupta','Kulkarni','Trivedi'];
$cities = ['Ahmedabad','Surat','Vadodara','Rajkot','Mumbai','Pune','Delhi','Jaipur','Indore','Bhopal',
    'Nagpur','Nashik','Bengaluru','Chennai','Hyderabad','Kolkata','Lucknow','Kochi','Patna','Gandhinagar'];
$pick = fn(array $a) => $a[mt_rand(0, count($a) - 1)];
mt_srand(2026);         // same data on every run

// One shared hash for test data only: hashing 500,000 times would take hours
$hash = password_hash('Demo@12345', PASSWORD_BCRYPT);
$now = time();

// Sends the collected rows as one multi-row INSERT
function flush_rows(mysqli $db, string $insert, array &$rows): void
{
    if ($rows) $db->query($insert . implode(',', $rows));
    $rows = [];
}
$email = fn(int $id) => sprintf('test%06d@example.test', $id);

// 2. Users. All values are generated here, so there is no user input to escape.
$insert = 'INSERT INTO users (id,name,email,mobile,city,status,password,gender,dob,country,created_at) VALUES ';
$rows = [];
$db->begin_transaction();
for ($id = 1; $id <= USERS; $id++) {
    $name = $pick($first) . ' ' . $pick($last);
    $mobile = (string) (7000000000 + $id);
    $city = $pick($cities);
    $status = ($id > 10 && mt_rand(1, 10) === 1) ? 'inactive' : 'active';   // test users 1-10 stay active
    $gender = $id % 2 ? 'female' : 'male';
    $dob = date('Y-m-d', mt_rand(0, 12000) * 86400);
    $created = date('Y-m-d H:i:s', $now - (USERS - $id) * 60);
    $rows[] = "($id,'$name','{$email($id)}','$mobile','$city','$status','$hash','$gender','$dob','India','$created')";
    if (count($rows) === BATCH) flush_rows($db, $insert, $rows);
    if ($id % 100000 === 0) echo "users: $id\n";
}
flush_rows($db, $insert, $rows);
$db->commit();

// 3. Login history, all older than one hour so nobody starts blocked
$insert = 'INSERT INTO login_history (user_id,attempted_email,success,attempted_at) VALUES ';
$db->begin_transaction();
for ($i = 1; $i <= HISTORY; $i++) {
    $id = mt_rand(1, USERS);
    $ok = mt_rand(1, 5) === 1 ? 0 : 1;
    $at = date('Y-m-d H:i:s', $now - mt_rand(3600, 31000000));
    $rows[] = "($id,'{$email($id)}',$ok,'$at')";
    if (count($rows) === BATCH) flush_rows($db, $insert, $rows);
    if ($i % 200000 === 0) echo "history: $i\n";
}
// 20 extra attempts for each test user, so their profile has a history
for ($i = 0; $i < 200; $i++) {
    $id = 1 + $i % 10;
    $at = date('Y-m-d H:i:s', $now - (2 + $i) * 3600);
    $rows[] = "($id,'{$email($id)}'," . ($i % 3 ? 1 : 0) . ",'$at')";
}
flush_rows($db, $insert, $rows);
$db->commit();

$db->query('ANALYZE TABLE users, login_history')->free();
$count = fn(string $t) => $db->query("SELECT COUNT(*) FROM $t")->fetch_row()[0];
printf("\nDONE\nusers: %d\nlogin_history: %d\nseconds taken: %.1f\n",
    $count('users'), $count('login_history'), microtime(true) - $start);
