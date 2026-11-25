-- NutriWise: additive changes to the nutriwise database (MySQL 8).
-- Run ONCE, after your existing dump. Nothing here drops or rewrites existing tables.
-- (ALTER ... ADD COLUMN and CREATE INDEX are not re-runnable in MySQL; the CREATE TABLE and INSERT IGNORE parts are.)

USE nutriwise;

-- 1. Allergens contained in each food (needed for allergen exclusion, US#59, and allergen warnings in search)
CREATE TABLE IF NOT EXISTS food_allergens (
  food_id     bigint unsigned NOT NULL,
  allergen_id int unsigned    NOT NULL,
  PRIMARY KEY (food_id, allergen_id),
  KEY fk_food_allergen_allergen (allergen_id),
  CONSTRAINT fk_food_allergen_food     FOREIGN KEY (food_id)     REFERENCES foods (food_id)         ON DELETE CASCADE,
  CONSTRAINT fk_food_allergen_allergen FOREIGN KEY (allergen_id) REFERENCES allergens (allergen_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. Dietary tags on recipes (needed to filter recommendations by dietary preference, US#58)
CREATE TABLE IF NOT EXISTS recipe_dietary_preferences (
  recipe_id     bigint unsigned NOT NULL,
  preference_id int unsigned    NOT NULL,
  PRIMARY KEY (recipe_id, preference_id),
  KEY fk_rdp_preference (preference_id),
  CONSTRAINT fk_rdp_recipe     FOREIGN KEY (recipe_id)     REFERENCES recipes (recipe_id)                 ON DELETE CASCADE,
  CONSTRAINT fk_rdp_preference FOREIGN KEY (preference_id) REFERENCES dietary_preferences (preference_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. Password reset (US#41). Store only a hash of the emailed token, never the token itself.
CREATE TABLE IF NOT EXISTS password_reset_tokens (
  token_id   bigint unsigned NOT NULL AUTO_INCREMENT,
  user_id    bigint unsigned NOT NULL,
  token_hash char(64)        NOT NULL,
  expires_at datetime        NOT NULL,
  used_at    datetime        DEFAULT NULL,
  created_at timestamp       NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (token_id),
  UNIQUE KEY uq_reset_token_hash (token_hash),
  KEY fk_reset_user (user_id),
  CONSTRAINT fk_reset_user FOREIGN KEY (user_id) REFERENCES users (user_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. Admin configuration (US#18 supported nutrients, US#19 external API configuration)
CREATE TABLE IF NOT EXISTS supported_nutrients (
  nutrient_id   int unsigned NOT NULL AUTO_INCREMENT,
  nutrient_key  varchar(50)  NOT NULL,
  display_name  varchar(100) NOT NULL,
  unit          varchar(20)  NOT NULL,
  is_enabled    tinyint(1)   NOT NULL DEFAULT 1,
  display_order int          NOT NULL DEFAULT 0,
  PRIMARY KEY (nutrient_id),
  UNIQUE KEY uq_nutrient_key (nutrient_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS api_configs (
  api_config_id   bigint unsigned NOT NULL AUTO_INCREMENT,
  service_name    varchar(100)    NOT NULL,
  base_url        varchar(255)    NOT NULL,
  api_key_env_var varchar(100)    DEFAULT NULL, -- NAME of the environment variable holding the key. Never store the key itself here.
  is_enabled      tinyint(1)      NOT NULL DEFAULT 1,
  last_checked_at datetime        DEFAULT NULL,
  last_status     varchar(30)     DEFAULT NULL,
  PRIMARY KEY (api_config_id),
  UNIQUE KEY uq_api_service (service_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. Record why/when an account was suspended (the admin suspend screens ask for a reason)
ALTER TABLE users
  ADD COLUMN suspension_reason varchar(500) DEFAULT NULL,
  ADD COLUMN suspended_at      datetime     DEFAULT NULL;

-- 6. Indexes for the queries the app runs most (daily/weekly/monthly reports, food and recipe search)
CREATE INDEX idx_food_logs_user_date  ON food_logs  (user_id, logged_at);
CREATE INDEX idx_water_logs_user_date ON water_logs (user_id, logged_at);
CREATE INDEX idx_foods_name           ON foods      (name);
CREATE INDEX idx_recipes_name         ON recipes    (name);

-- 7. Starter data (same lists the app's Goals screen uses)
INSERT IGNORE INTO allergens (name) VALUES
  ('Peanuts'), ('Tree nuts'), ('Dairy'), ('Eggs'), ('Shellfish'), ('Fish'), ('Soy'), ('Gluten');

INSERT IGNORE INTO dietary_preferences (name) VALUES
  ('Vegetarian'), ('Vegan'), ('Pescatarian'), ('Halal'), ('Gluten-free'), ('Low-carb');

INSERT IGNORE INTO supported_nutrients (nutrient_key, display_name, unit, display_order) VALUES
  ('calories', 'Calories', 'kcal', 1),
  ('protein',  'Protein',  'g',    2),
  ('omega3',   'Omega-3',  'g',    3),
  ('omega6',   'Omega-6',  'g',    4),
  ('water',    'Water',    'ml',   5);
