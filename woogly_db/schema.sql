-- Fresh test database only. Back up existing woogly before migration.
CREATE DATABASE IF NOT EXISTS woogly_task CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE woogly_task;
CREATE TABLE IF NOT EXISTS users (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 name VARCHAR(100) NOT NULL,
 email VARCHAR(254) NOT NULL,
 contact VARCHAR(20) NOT NULL,
 gender VARCHAR(20) NULL,
 dob DATE NULL,
 country VARCHAR(100) NULL,
 password VARCHAR(255) NOT NULL,
 city VARCHAR(100) NOT NULL DEFAULT '',
 status ENUM('active','inactive') NOT NULL DEFAULT 'active',
 created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 locked_until DATETIME NULL,
 UNIQUE KEY uq_email(email), UNIQUE KEY uq_contact(contact),
 KEY idx_name_id(name,id), KEY idx_city_status_id(city,status,id)
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS login_history (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 user_id BIGINT UNSIGNED NULL,
 attempted_email VARCHAR(254) NOT NULL,
 success TINYINT(1) NOT NULL,
 attempted_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY (user_id) REFERENCES users(id),
 KEY idx_user_time(user_id,attempted_at,id),
 KEY idx_user_success_time(user_id,success,attempted_at)
) ENGINE=InnoDB;
