-- NutriWise Phase 2B.5: user-specific, effective-dated custom nutrient goals.
-- BACK UP nutriwise first. Apply ONCE in MySQL Workbench, after Phase 2A.
-- Does not modify food catalogue, food logs, or existing fixed nutrition goals.
USE nutriwise;

CREATE TABLE IF NOT EXISTS user_custom_nutrient_goals (
    user_id BIGINT UNSIGNED NOT NULL,
    nutrient_id BIGINT UNSIGNED NOT NULL,
    effective_from DATE NOT NULL,
    target_amount DECIMAL(12,4) NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, nutrient_id, effective_from),
    KEY idx_ucng_user_effective (user_id, effective_from),
    CONSTRAINT fk_ucng_user FOREIGN KEY (user_id)
        REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_ucng_nutrient FOREIGN KEY (nutrient_id)
        REFERENCES nutrient_definitions(nutrient_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- A NULL target_amount is a deliberate "goal cleared" entry, preserving
-- earlier effective dates. Do not treat it as a measured zero.
