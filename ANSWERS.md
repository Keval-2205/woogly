# Answers

## 1. How does the app talk to MariaDB? What could go wrong if published?
The Flutter app never connects to the database. It sends POST requests to PHP files on Apache; PHP runs prepared
statements and returns JSON. PHP connects as `woogly_api`, a database user that can only read and write the three
app tables. Requests from other devices must use HTTPS. Login creates a random token that expires after 8 hours;
only its hash is stored, and logout or deactivation deletes it.
Risks that remain if published: there are no roles, so any logged-in user can edit or deactivate others; anyone who
knows an email can get it blocked with 5 wrong passwords; registration has no rate limit; and XAMPP is a
development stack. I would add admin roles, per-IP rate limiting and a properly configured server with a public
certificate and backups.

## 2. "Starts with ra" or "contains ra": which is faster?
Starts with. On my data, counting name matches took 35 ms (66,656 rows examined) for 'ra%' and 559 ms (500,003 rows)
for '%ra%'. A B-tree index is sorted from the first character, so 'ra%' is one continuous range. With a leading %,
the start is unknown, so every row (or index entry) has to be checked.

## 3. Is loading deep in the list slower?
With OFFSET, yes: MariaDB reads the 250,000 skipped rows and discards them (295 ms, 250,025 rows examined).
I use keyset pagination, `WHERE id > last_seen_id ORDER BY id LIMIT 25`, which jumps to that point in the primary
key (0.33 ms, 25 rows), so it costs the same as the first page. The trade-off is that you cannot jump straight to
an arbitrary page number.

## 4. Two phones register the same email at the same moment
Both requests reach the database, but the UNIQUE key on email lets only one insert succeed. The other gets error
1062, which the API turns into "Email already registered". "Check first, then insert" is not enough because both
requests can check before either has inserted, and both see that the email is free.

## 5. Why is one shared password hash unacceptable for real users?
I used one hash only to generate test data quickly, since bcrypt is deliberately slow. For real users it would mean
they all have the same password, so learning one opens every account. Each real password must be hashed separately
with its own random salt, which password_hash() does, so even equal passwords give different hashes and an attacker
has to crack each one on its own.
