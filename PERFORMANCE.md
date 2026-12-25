# Performance

Measured on: Windows NT 10.0 (AMD64), 2026-12-25 06:11. MariaDB 10.4.32-MariaDB.
users: 500002, login_history: 1000230. Median of 5 runs, warm cache, timed from PHP.

**Before** = the same data with only the primary key (the deep list also uses OFFSET). **After** = the indexes in sql/schema.sql and keyset pagination.
Rows examined = change in MariaDB's Handler_read counters.

| Operation | Time before | Time after | Rows examined (before -> after) | Index used |
|---|---|---|---|---|
| Login (find user by email) | 1928.95 ms | 0.19 ms | 500003 -> 1 | uq_email |
| User list, first load | 0.36 ms | 0.36 ms | 25 -> 25 | PRIMARY |
| User list, at about 2,50,000 | 294.88 ms | 0.33 ms | 250025 -> 25 | PRIMARY |
| Search by name prefix (ra) | 1013.44 ms | 1.48 ms | 1000307 -> 303 | PRIMARY, uq_email, uq_mobile |
| Search with no match (zzz) | 1534.51 ms | 0.53 ms | 1500011 -> 5 | PRIMARY, idx_name, uq_email, uq_mobile |
| Search broad prefix (test) | 1035.05 ms | 1.77 ms | 1000158 -> 154 | PRIMARY, idx_name, uq_mobile |
| Filter city + status | 8.74 ms | 0.90 ms | 4921 -> 25 | idx_city_status |
| Last 10 login attempts | 709.63 ms | 0.25 ms | 1000231 -> 10 | idx_user_time |

All required operations take under 1 second after the changes (slowest here: 1.77 ms, database time only).

## What changed and why
- **Login:** unique index on email. One index lookup instead of a full table scan.
- **User list, first load:** no real change. The primary key already reads just 25 rows.
- **Deep list:** keyset pagination (`id > last_id`) replaces OFFSET, which reads and throws away every skipped row.
- **Search:** one indexed query per column (name, email, mobile) joined with UNION, instead of scanning all rows.
  For a common prefix MariaDB may walk the primary key and stop after 25 matches, which is why PRIMARY appears.
- **City + status:** composite index (city, status). InnoDB appends the primary key, so results are already in id order.
- **Last 10 attempts:** index (user_id, attempted_at) finds the user's rows already sorted by time.
- **Cost of indexes:** they use disk space and make inserts a little slower.

## SELECT COUNT(*) screenshots
`SELECT COUNT(*) FROM users;`

![users count](screenshots/users-count.png)

`SELECT COUNT(*) FROM login_history;`

![login history count](screenshots/history-count.png)

## Starts with vs contains (name, COUNT of all matches)

| Pattern | Time | Rows examined |
|---|---|---|
| 'ra%' | 35.22 ms | 66656 |
| '%ra%' | 559.33 ms | 500003 |

## ANALYZE output

### Login (find user by email)
```sql
SELECT id,password,status,locked_until FROM users WHERE email='test250000@example.test';
```
Before:
```
id=1 | select_type=SIMPLE | table=users_before | type=ALL | possible_keys=NULL | key=NULL | key_len=NULL | ref=NULL | rows=494829 | r_rows=500002.00 | filtered=100.00 | r_filtered=0.00 | Extra=Using where
```
After:
```
id=1 | select_type=SIMPLE | table=users | type=const | possible_keys=uq_email | key=uq_email | key_len=766 | ref=const | rows=1 | r_rows=NULL | filtered=100.00 | r_filtered=NULL | Extra=
```

### User list, first load
```sql
SELECT id,name,email,mobile,city,status,created_at FROM users WHERE id > 0 ORDER BY id LIMIT 25;
```
Before:
```
id=1 | select_type=SIMPLE | table=users_before | type=range | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=NULL | rows=247414 | r_rows=25.00 | filtered=100.00 | r_filtered=100.00 | Extra=Using where
```
After:
```
id=1 | select_type=SIMPLE | table=users | type=range | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=NULL | rows=247942 | r_rows=25.00 | filtered=100.00 | r_filtered=100.00 | Extra=Using where
```

### User list, at about 2,50,000
```sql
SELECT id,name,email,mobile,city,status,created_at FROM users WHERE id > 250000 ORDER BY id LIMIT 25;
```
Before:
```
id=1 | select_type=SIMPLE | table=users_before | type=index | possible_keys=NULL | key=PRIMARY | key_len=4 | ref=NULL | rows=494829 | r_rows=250025.00 | filtered=100.00 | r_filtered=100.00 | Extra=
```
After:
```
id=1 | select_type=SIMPLE | table=users | type=range | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=NULL | rows=247942 | r_rows=25.00 | filtered=100.00 | r_filtered=100.00 | Extra=Using where
```

### Search by name prefix (ra)
```sql
SELECT u.id,u.name,u.email,u.mobile,u.city,u.status,u.created_at
            FROM ((SELECT id FROM users WHERE name LIKE 'ra%' ESCAPE '=' AND id > 0 ORDER BY id LIMIT 25) UNION (SELECT id FROM users WHERE email LIKE 'ra%' ESCAPE '=' AND id > 0 ORDER BY id LIMIT 25) UNION (SELECT id FROM users WHERE mobile LIKE 'ra%' ESCAPE '=' AND id > 0 ORDER BY id LIMIT 25) ORDER BY id LIMIT 25) t
            JOIN users u ON u.id = t.id ORDER BY u.id;
```
Before:
```
id=1 | select_type=PRIMARY | table=<derived2> | type=ALL | possible_keys=NULL | key=NULL | key_len=NULL | ref=NULL | rows=75 | r_rows=25.00 | filtered=100.00 | r_filtered=100.00 | Extra=Using filesort
id=1 | select_type=PRIMARY | table=u | type=eq_ref | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=t.id | rows=1 | r_rows=1.00 | filtered=100.00 | r_filtered=100.00 | Extra=
id=2 | select_type=DERIVED | table=users_before | type=range | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=NULL | rows=247414 | r_rows=174.00 | filtered=100.00 | r_filtered=14.37 | Extra=Using where
id=3 | select_type=UNION | table=users_before | type=range | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=NULL | rows=247414 | r_rows=500002.00 | filtered=100.00 | r_filtered=0.00 | Extra=Using where
id=4 | select_type=UNION | table=users_before | type=range | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=NULL | rows=247414 | r_rows=500002.00 | filtered=100.00 | r_filtered=0.00 | Extra=Using where
id=NULL | select_type=UNION RESULT | table=<union2,3,4> | type=ALL | possible_keys=NULL | key=NULL | key_len=NULL | ref=NULL | rows=NULL | r_rows=25.00 | filtered=NULL | r_filtered=NULL | Extra=Using filesort
```
After:
```
id=1 | select_type=PRIMARY | table=<derived2> | type=ALL | possible_keys=NULL | key=NULL | key_len=NULL | ref=NULL | rows=25 | r_rows=25.00 | filtered=100.00 | r_filtered=100.00 | Extra=Using filesort
id=1 | select_type=PRIMARY | table=u | type=eq_ref | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=t.id | rows=1 | r_rows=1.00 | filtered=100.00 | r_filtered=100.00 | Extra=
id=2 | select_type=DERIVED | table=users | type=range | possible_keys=PRIMARY,idx_name | key=PRIMARY | key_len=4 | ref=NULL | rows=247942 | r_rows=174.00 | filtered=49.85 | r_filtered=14.37 | Extra=Using where
id=3 | select_type=UNION | table=users | type=range | possible_keys=PRIMARY,uq_email | key=uq_email | key_len=766 | ref=NULL | rows=1 | r_rows=0.00 | filtered=50.00 | r_filtered=100.00 | Extra=Using where; Using index; Using filesort
id=4 | select_type=UNION | table=users | type=range | possible_keys=PRIMARY,uq_mobile | key=uq_mobile | key_len=40 | ref=NULL | rows=1 | r_rows=0.00 | filtered=50.00 | r_filtered=100.00 | Extra=Using where; Using index; Using filesort
id=NULL | select_type=UNION RESULT | table=<union2,3,4> | type=ALL | possible_keys=NULL | key=NULL | key_len=NULL | ref=NULL | rows=NULL | r_rows=25.00 | filtered=NULL | r_filtered=NULL | Extra=Using filesort
```

### Search with no match (zzz)
```sql
SELECT u.id,u.name,u.email,u.mobile,u.city,u.status,u.created_at
            FROM ((SELECT id FROM users WHERE name LIKE 'zzz%' ESCAPE '=' AND id > 0 ORDER BY id LIMIT 25) UNION (SELECT id FROM users WHERE email LIKE 'zzz%' ESCAPE '=' AND id > 0 ORDER BY id LIMIT 25) UNION (SELECT id FROM users WHERE mobile LIKE 'zzz%' ESCAPE '=' AND id > 0 ORDER BY id LIMIT 25) ORDER BY id LIMIT 25) t
            JOIN users u ON u.id = t.id ORDER BY u.id;
```
Before:
```
id=1 | select_type=PRIMARY | table=<derived2> | type=ALL | possible_keys=NULL | key=NULL | key_len=NULL | ref=NULL | rows=75 | r_rows=0.00 | filtered=100.00 | r_filtered=100.00 | Extra=Using filesort
id=1 | select_type=PRIMARY | table=u | type=eq_ref | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=t.id | rows=1 | r_rows=NULL | filtered=100.00 | r_filtered=NULL | Extra=
id=2 | select_type=DERIVED | table=users_before | type=range | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=NULL | rows=247414 | r_rows=500002.00 | filtered=100.00 | r_filtered=0.00 | Extra=Using where
id=3 | select_type=UNION | table=users_before | type=range | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=NULL | rows=247414 | r_rows=500002.00 | filtered=100.00 | r_filtered=0.00 | Extra=Using where
id=4 | select_type=UNION | table=users_before | type=range | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=NULL | rows=247414 | r_rows=500002.00 | filtered=100.00 | r_filtered=0.00 | Extra=Using where
id=NULL | select_type=UNION RESULT | table=<union2,3,4> | type=ALL | possible_keys=NULL | key=NULL | key_len=NULL | ref=NULL | rows=NULL | r_rows=0.00 | filtered=NULL | r_filtered=NULL | Extra=Using filesort
```
After:
```
id=1 | select_type=PRIMARY | table=<derived2> | type=ALL | possible_keys=NULL | key=NULL | key_len=NULL | ref=NULL | rows=2 | r_rows=0.00 | filtered=100.00 | r_filtered=100.00 | Extra=Using filesort
id=1 | select_type=PRIMARY | table=u | type=eq_ref | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=t.id | rows=1 | r_rows=NULL | filtered=100.00 | r_filtered=NULL | Extra=
id=2 | select_type=DERIVED | table=users | type=range | possible_keys=PRIMARY,idx_name | key=idx_name | key_len=406 | ref=NULL | rows=1 | r_rows=0.00 | filtered=100.00 | r_filtered=100.00 | Extra=Using where; Using index; Using filesort
id=3 | select_type=UNION | table=users | type=range | possible_keys=PRIMARY,uq_email | key=uq_email | key_len=766 | ref=NULL | rows=1 | r_rows=0.00 | filtered=50.00 | r_filtered=100.00 | Extra=Using where; Using index; Using filesort
id=4 | select_type=UNION | table=users | type=range | possible_keys=PRIMARY,uq_mobile | key=uq_mobile | key_len=40 | ref=NULL | rows=1 | r_rows=0.00 | filtered=50.00 | r_filtered=100.00 | Extra=Using where; Using index; Using filesort
id=NULL | select_type=UNION RESULT | table=<union2,3,4> | type=ALL | possible_keys=NULL | key=NULL | key_len=NULL | ref=NULL | rows=NULL | r_rows=0.00 | filtered=NULL | r_filtered=NULL | Extra=Using filesort
```

### Search broad prefix (test)
```sql
SELECT u.id,u.name,u.email,u.mobile,u.city,u.status,u.created_at
            FROM ((SELECT id FROM users WHERE name LIKE 'test%' ESCAPE '=' AND id > 0 ORDER BY id LIMIT 25) UNION (SELECT id FROM users WHERE email LIKE 'test%' ESCAPE '=' AND id > 0 ORDER BY id LIMIT 25) UNION (SELECT id FROM users WHERE mobile LIKE 'test%' ESCAPE '=' AND id > 0 ORDER BY id LIMIT 25) ORDER BY id LIMIT 25) t
            JOIN users u ON u.id = t.id ORDER BY u.id;
```
Before:
```
id=1 | select_type=PRIMARY | table=<derived2> | type=ALL | possible_keys=NULL | key=NULL | key_len=NULL | ref=NULL | rows=75 | r_rows=25.00 | filtered=100.00 | r_filtered=100.00 | Extra=Using filesort
id=1 | select_type=PRIMARY | table=u | type=eq_ref | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=t.id | rows=1 | r_rows=1.00 | filtered=100.00 | r_filtered=100.00 | Extra=
id=2 | select_type=DERIVED | table=users_before | type=range | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=NULL | rows=247414 | r_rows=500002.00 | filtered=100.00 | r_filtered=0.00 | Extra=Using where
id=3 | select_type=UNION | table=users_before | type=range | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=NULL | rows=247414 | r_rows=25.00 | filtered=100.00 | r_filtered=100.00 | Extra=Using where
id=4 | select_type=UNION | table=users_before | type=range | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=NULL | rows=247414 | r_rows=500002.00 | filtered=100.00 | r_filtered=0.00 | Extra=Using where
id=NULL | select_type=UNION RESULT | table=<union2,3,4> | type=ALL | possible_keys=NULL | key=NULL | key_len=NULL | ref=NULL | rows=NULL | r_rows=25.00 | filtered=NULL | r_filtered=NULL | Extra=Using filesort
```
After:
```
id=1 | select_type=PRIMARY | table=<derived2> | type=ALL | possible_keys=NULL | key=NULL | key_len=NULL | ref=NULL | rows=26 | r_rows=25.00 | filtered=100.00 | r_filtered=100.00 | Extra=Using filesort
id=1 | select_type=PRIMARY | table=u | type=eq_ref | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=t.id | rows=1 | r_rows=1.00 | filtered=100.00 | r_filtered=100.00 | Extra=
id=2 | select_type=DERIVED | table=users | type=range | possible_keys=PRIMARY,idx_name | key=idx_name | key_len=406 | ref=NULL | rows=1 | r_rows=0.00 | filtered=100.00 | r_filtered=100.00 | Extra=Using where; Using index; Using filesort
id=3 | select_type=UNION | table=users | type=range | possible_keys=PRIMARY,uq_email | key=PRIMARY | key_len=4 | ref=NULL | rows=247942 | r_rows=25.00 | filtered=50.00 | r_filtered=100.00 | Extra=Using where
id=4 | select_type=UNION | table=users | type=range | possible_keys=PRIMARY,uq_mobile | key=uq_mobile | key_len=40 | ref=NULL | rows=1 | r_rows=0.00 | filtered=50.00 | r_filtered=100.00 | Extra=Using where; Using index; Using filesort
id=NULL | select_type=UNION RESULT | table=<union2,3,4> | type=ALL | possible_keys=NULL | key=NULL | key_len=NULL | ref=NULL | rows=NULL | r_rows=25.00 | filtered=NULL | r_filtered=NULL | Extra=Using filesort
```

### Filter city + status
```sql
SELECT id,name,email,mobile,city,status,created_at FROM users WHERE id > 0 AND city = 'Surat' AND status = 'inactive' ORDER BY id LIMIT 25;
```
Before:
```
id=1 | select_type=SIMPLE | table=users_before | type=range | possible_keys=PRIMARY | key=PRIMARY | key_len=4 | ref=NULL | rows=247414 | r_rows=4921.00 | filtered=100.00 | r_filtered=0.51 | Extra=Using where
```
After:
```
id=1 | select_type=SIMPLE | table=users | type=range | possible_keys=PRIMARY,idx_city_status | key=idx_city_status | key_len=407 | ref=NULL | rows=2520 | r_rows=25.00 | filtered=100.00 | r_filtered=100.00 | Extra=Using index condition
```

### Last 10 login attempts
```sql
SELECT attempted_at,success FROM login_history WHERE user_id=5 ORDER BY attempted_at DESC,id DESC LIMIT 10;
```
Before:
```
id=1 | select_type=SIMPLE | table=history_before | type=ALL | possible_keys=NULL | key=NULL | key_len=NULL | ref=NULL | rows=996546 | r_rows=10.00 | filtered=100.00 | r_filtered=100.00 | Extra=Using where; Using filesort
```
After:
```
id=1 | select_type=SIMPLE | table=login_history | type=ref | possible_keys=idx_user_time | key=idx_user_time | key_len=5 | ref=const | rows=22 | r_rows=10.00 | filtered=100.00 | r_filtered=100.00 | Extra=Using where
```
