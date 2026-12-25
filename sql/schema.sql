-- WARNING: drops and recreates woogly_app (test data only)
DROP DATABASE IF EXISTS woogly_app;
CREATE DATABASE woogly_app CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE woogly_app;

CREATE TABLE users (
  id           INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  name         VARCHAR(100) NOT NULL,
  email        VARCHAR(191) NOT NULL,
  mobile       CHAR(10)     NOT NULL,
  city         VARCHAR(100) NOT NULL DEFAULT '',
  status       ENUM('active','inactive') NOT NULL DEFAULT 'active',
  password     VARCHAR(255) NOT NULL,          -- bcrypt hash only
  gender       VARCHAR(10)  NOT NULL,
  dob          DATE         NOT NULL,
  country      VARCHAR(60)  NOT NULL DEFAULT 'India',
  locked_until DATETIME     NULL,
  created_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_email (email),                 -- login, unique email, email search
  UNIQUE KEY uq_mobile (mobile),               -- unique mobile, mobile search
  KEY idx_name (name),                         -- name prefix search
  KEY idx_city_status (city, status)           -- city / city+status filter
) ENGINE=InnoDB;

CREATE TABLE login_history (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  user_id         INT UNSIGNED NULL,           -- NULL = unknown email
  attempted_email VARCHAR(191) NOT NULL,
  success         TINYINT(1)   NOT NULL,
  attempted_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_user_time (user_id, attempted_at),   -- last 10 attempts, lockout count
  CONSTRAINT fk_history_user FOREIGN KEY (user_id) REFERENCES users(id)
) ENGINE=InnoDB;

-- One row per logged-in session. Only a SHA-256 hash of the token is stored.
CREATE TABLE api_tokens (
  token_hash CHAR(64)     NOT NULL PRIMARY KEY,
  user_id    INT UNSIGNED NOT NULL,
  expires_at DATETIME     NOT NULL,
  KEY idx_token_user (user_id),
  CONSTRAINT fk_token_user FOREIGN KEY (user_id) REFERENCES users(id)
) ENGINE=InnoDB;
