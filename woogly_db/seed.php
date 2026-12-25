<?php
// CLI only. Run schema.sql first. Fresh woogly_task database only.
if (PHP_SAPI !== 'cli') { http_response_code(403); exit; }
mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);
$start = microtime(true);
$db = new mysqli(getenv('DB_HOST') ?: '127.0.0.1', getenv('DB_USER') ?: 'root', getenv('DB_PASS') ?: '', 'woogly_task');
$db->set_charset('utf8mb4');
if ((int)$db->query('SELECT COUNT(*) n FROM users')->fetch_assoc()['n'] !== 0 || (int)$db->query('SELECT COUNT(*) n FROM login_history')->fetch_assoc()['n'] !== 0) { fwrite(STDERR,"Tables must be empty; no data changed.\n"); exit(1); }
// Shared hash is for synthetic test data only. Password: Demo@12345
$hash = password_hash('Demo@12345', PASSWORD_DEFAULT);
$cities = ['Ahmedabad','Surat','Vadodara','Rajkot','Mumbai','Pune','Delhi','Jaipur'];
try {
 for ($base=1; $base<=500000; $base+=1000) {
  $db->begin_transaction(); $values=[];
  for ($i=$base; $i<$base+1000; $i++) {
   $city=$cities[($i-1)%count($cities)];
   $name=sprintf('Rana Test %06d',$i);
   $email=sprintf('test%06d@example.test',$i);
   $contact=(string)(6000000000+$i);
   $h=$db->real_escape_string($hash);
   $values[]="('$name','$email','$contact','$city','$h')";
  }
  $db->query('INSERT INTO users(name,email,contact,city,password) VALUES '.implode(',',$values));
  $db->commit();
  if ($base % 50000 === 1) echo "Users through ".($base+999)."\n";
 }
 // Join by actual user IDs, so no assumption about auto-increment start.
 $db->begin_transaction();
 $db->query("INSERT INTO login_history(user_id,attempted_email,success,attempted_at) SELECT id,email,1,NOW()-INTERVAL 2 DAY FROM users");
 $db->commit();
 $db->begin_transaction();
 $db->query("INSERT INTO login_history(user_id,attempted_email,success,attempted_at) SELECT id,email,1,NOW()-INTERVAL 1 DAY FROM users");
 $db->commit();
 echo 'Users: '.$db->query('SELECT COUNT(*) n FROM users')->fetch_assoc()['n']."\n";
 echo 'History: '.$db->query('SELECT COUNT(*) n FROM login_history')->fetch_assoc()['n']."\n";
 echo 'Elapsed seconds: '.round(microtime(true)-$start,2)."\n";
} catch (Throwable $e) { $db->rollback(); fwrite(STDERR,"Seed failed; partial batches may exist: ".$e->getMessage()."\n"); exit(1); }
