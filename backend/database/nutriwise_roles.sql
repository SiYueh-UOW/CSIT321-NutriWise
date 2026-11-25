-- NutriWise: roles ("user profiles" in the admin stories) + user_details rename. MySQL 8.
-- Run ONCE, after nutriwise_additions.sql.
--
-- Meaning of the words after this change:
--   roles        = what the admin stories call a "user profile" (#3-#7): a named role the admin can create, view, update, suspend, search
--   user_details = personal info of an app user (height, weight, etc.), previously named user_profiles
--   users        = the login account (#8-#12): email, password hash, status, and which role it has

USE nutriwise;

-- 1. Roles. access_type decides which part of the app the role opens (admin portal or app-user screens).
CREATE TABLE IF NOT EXISTS roles (
  role_id           int unsigned NOT NULL AUTO_INCREMENT,
  name              varchar(50)  NOT NULL,
  description       varchar(255) DEFAULT NULL,
  access_type       enum('ADMIN','USER') NOT NULL,
  status            enum('ACTIVE','SUSPENDED') NOT NULL DEFAULT 'ACTIVE',
  suspension_reason varchar(500) DEFAULT NULL,
  created_at        timestamp    NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at        timestamp    NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (role_id),
  UNIQUE KEY uq_role_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT IGNORE INTO roles (name, description, access_type) VALUES
  ('ADMIN', 'System administrator', 'ADMIN'),
  ('USER',  'Regular app user',     'USER');

-- 2. Point users at roles instead of the fixed ENUM (existing rows are carried over by name).
ALTER TABLE users ADD COLUMN role_id int unsigned NULL AFTER password_hash;

UPDATE users u
JOIN roles r ON r.name = u.`role`
SET u.role_id = r.role_id;

ALTER TABLE users
  MODIFY role_id int unsigned NOT NULL,
  ADD KEY idx_users_role (role_id),
  ADD CONSTRAINT fk_user_role FOREIGN KEY (role_id) REFERENCES roles (role_id),
  DROP COLUMN `role`;

-- 3. Personal details table gets a name that no longer clashes with "user profile" (= role).
RENAME TABLE user_profiles TO user_details;
