-- Run from the project folder:  mysql -u root -p -e "source sql/generate.sql"
-- 500,000 users and 1,000,200 login rows. Uses MariaDB's sequence engine (seq_1_to_N).
SET @start = NOW(6);
SOURCE sql/schema.sql;

-- All test users share the password Demo@12345 (test data only, see ANSWERS.md)
SET @hash = '$2y$10$mc1RJk1JJRNu2pZuPNFZKuTlNf2.HE6sKZxm1NT2bnXKKtSfDFjBa';

INSERT INTO users (id,name,email,mobile,city,status,password,gender,dob,country,created_at)
SELECT seq,
  CONCAT(
    ELT(1 + CRC32(CONCAT('f',seq)) % 30,
      'Aarav','Aditi','Akash','Amit','Anjali','Arjun','Deepa','Dev','Divya','Gaurav',
      'Isha','Karan','Kavya','Keval','Meera','Mohit','Neha','Nikhil','Pooja','Priya',
      'Rahul','Raj','Ramesh','Ravi','Riya','Rohan','Sanjay','Sneha','Tanvi','Vikram'),
    ' ',
    ELT(1 + CRC32(CONCAT('l',seq)) % 15,
      'Patel','Shah','Rana','Mehta','Joshi','Sharma','Verma','Desai','Nair','Iyer',
      'Reddy','Singh','Gupta','Kulkarni','Trivedi')),
  CONCAT('test', LPAD(seq,6,'0'), '@example.test'),
  CAST(7000000000 + seq AS CHAR),
  ELT(1 + CRC32(CONCAT('c',seq)) % 20,
      'Ahmedabad','Surat','Vadodara','Rajkot','Mumbai','Pune','Delhi','Jaipur','Indore','Bhopal',
      'Nagpur','Nashik','Bengaluru','Chennai','Hyderabad','Kolkata','Lucknow','Kochi','Patna','Gandhinagar'),
  IF(seq > 10 AND CRC32(CONCAT('s',seq)) % 10 = 0, 'inactive', 'active'),
  @hash,
  ELT(1 + seq % 2, 'male','female'),
  '1970-01-01' + INTERVAL (CRC32(CONCAT('d',seq)) % 12000) DAY,
  'India',
  NOW() - INTERVAL (500000 - seq) MINUTE
FROM seq_1_to_500000;

-- 1,000,000 attempts spread over users, all older than one hour (nobody starts blocked)
INSERT INTO login_history (user_id,attempted_email,success,attempted_at)
SELECT u, CONCAT('test', LPAD(u,6,'0'), '@example.test'),
       CRC32(CONCAT('ok',seq)) % 5 > 0,
       NOW() - INTERVAL (3600 + CRC32(CONCAT('t',seq)) % 31000000) SECOND
FROM (SELECT seq, 1 + CRC32(CONCAT('u',seq)) % 500000 AS u FROM seq_1_to_1000000) x;

-- Give test users 1 to 10 a visible history
INSERT INTO login_history (user_id,attempted_email,success,attempted_at)
SELECT 1 + seq % 10, CONCAT('test', LPAD(1 + seq % 10,6,'0'), '@example.test'),
       seq % 3 > 0, NOW() - INTERVAL (2 + seq) HOUR
FROM seq_1_to_200;

ANALYZE TABLE users, login_history;
SELECT (SELECT COUNT(*) FROM users) AS users,
       (SELECT COUNT(*) FROM login_history) AS login_history,
       ROUND(TIMESTAMPDIFF(MICROSECOND, @start, NOW(6))/1000000, 1) AS seconds_taken;
