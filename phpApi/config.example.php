<?php
// tools/setup.php creates the real config.php. Never commit config.php.
return [
    'db_host' => '127.0.0.1',
    'db_port' => 3306,
    'db_name' => 'woogly_app',
    'db_user' => 'woogly_api',
    'db_pass' => 'CHANGE_ME',
    'allow_http' => false,   // true only for short tests on a trusted network
];
