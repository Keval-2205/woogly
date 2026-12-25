<?php
// Creates the limited database user, the token table and phpApi/config.php.
// Run from the project folder:  C:\xampp\php\php.exe tools/setup.php
// If root has a password:       set DB_ROOT_PASS=yourpassword   (first, same window)
mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);
$db = new mysqli('127.0.0.1', 'root', getenv('DB_ROOT_PASS') ?: '', 'woogly_app', 3306);

$db->query('CREATE TABLE IF NOT EXISTS api_tokens (
    token_hash CHAR(64) NOT NULL PRIMARY KEY,
    user_id INT UNSIGNED NOT NULL,
    expires_at DATETIME NOT NULL,
    KEY idx_token_user (user_id),
    CONSTRAINT fk_token_user FOREIGN KEY (user_id) REFERENCES users(id)
) ENGINE=InnoDB');

$pass = bin2hex(random_bytes(24));   // random, never typed or committed
foreach (["'woogly_api'@'localhost'", "'woogly_api'@'127.0.0.1'"] as $user) {
    $db->query("CREATE USER IF NOT EXISTS $user IDENTIFIED BY '$pass'");
    $db->query("ALTER USER $user IDENTIFIED BY '$pass'");
    // Only what the API needs: no DROP, ALTER or access to other databases
    $db->query("GRANT SELECT, INSERT, UPDATE ON woogly_app.users TO $user");
    $db->query("GRANT SELECT, INSERT ON woogly_app.login_history TO $user");
    $db->query("GRANT SELECT, INSERT, DELETE ON woogly_app.api_tokens TO $user");
}

$config = "<?php\nreturn " . var_export([
    'db_host' => '127.0.0.1', 'db_port' => 3306, 'db_name' => 'woogly_app',
    'db_user' => 'woogly_api', 'db_pass' => $pass, 'allow_http' => false,
], true) . ";\n";
file_put_contents(__DIR__ . '/../phpApi/config.php', $config);
echo "Done. Database user woogly_api created and phpApi/config.php written.\n";
