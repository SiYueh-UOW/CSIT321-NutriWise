-- NutriWise US#18 phase 2A. Apply ONCE to your backed-up local MySQL DB.
-- Additive only: DOES NOT touch existing foods, food_logs, goals, or water_logs.
USE nutriwise;

CREATE TABLE IF NOT EXISTS nutrient_definitions (
    nutrient_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    code VARCHAR(64) NOT NULL,
    name VARCHAR(100) NOT NULL,
    unit VARCHAR(20) NOT NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (nutrient_id),
    UNIQUE KEY uq_nutrient_code (code),
    UNIQUE KEY uq_nutrient_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Food values per the food's DEFAULT serving (never assume 100 g).
-- Missing row means unknown/not provided, NOT zero.
CREATE TABLE IF NOT EXISTS food_nutrient_values (
    food_id BIGINT UNSIGNED NOT NULL,
    nutrient_id BIGINT UNSIGNED NOT NULL,
    amount DECIMAL(12,4) NOT NULL,
    PRIMARY KEY (food_id, nutrient_id),
    CONSTRAINT fk_fnv_food FOREIGN KEY (food_id) REFERENCES foods(food_id) ON DELETE CASCADE,
    CONSTRAINT fk_fnv_definition FOREIGN KEY (nutrient_id)
      REFERENCES nutrient_definitions(nutrient_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Saved per-log snapshots preserve history if food entries later change.
CREATE TABLE IF NOT EXISTS food_log_nutrient_values (
    food_log_id BIGINT UNSIGNED NOT NULL,
    nutrient_id BIGINT UNSIGNED NOT NULL,
    amount DECIMAL(12,4) NOT NULL,
    PRIMARY KEY (food_log_id, nutrient_id),
    CONSTRAINT fk_flnv_log FOREIGN KEY (food_log_id)
      REFERENCES food_logs(food_log_id) ON DELETE CASCADE,
    CONSTRAINT fk_flnv_definition FOREIGN KEY (nutrient_id)
      REFERENCES nutrient_definitions(nutrient_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- The value tables intentionally start empty. Phase 2B integrates food
-- nutrient entry, snapshot creation, and nutrition summaries/reports.
