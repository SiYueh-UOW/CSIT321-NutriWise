-- NutriWise gap closure: run ONCE after existing schema and nutriwise_additions.sql.
-- Existing tables password_reset_tokens and api_configs are REUSED.
USE nutriwise;
CREATE TABLE IF NOT EXISTS admin_notification_preferences (
    user_id BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    new_registrations TINYINT(1) NOT NULL DEFAULT 1,
    suspicious_activity TINYINT(1) NOT NULL DEFAULT 1,
    flagged_content TINYINT(1) NOT NULL DEFAULT 1,
    system_errors TINYINT(1) NOT NULL DEFAULT 1,
    weekly_summary TINYINT(1) NOT NULL DEFAULT 0,
    CONSTRAINT fk_admin_notification_preference_user
      FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS google_identities (
    google_sub VARCHAR(255) NOT NULL PRIMARY KEY,
    user_id BIGINT UNSIGNED NOT NULL UNIQUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_google_identity_user
      FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS reset_code_attempts (
    token_id BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    attempts INT NOT NULL DEFAULT 0,
    CONSTRAINT fk_reset_attempt_token FOREIGN KEY (token_id)
       REFERENCES password_reset_tokens(token_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
