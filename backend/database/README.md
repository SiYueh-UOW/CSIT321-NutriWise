# NutriWise — Database Setup Guide

This guide explains how to set up, verify, and safely update the NutriWise MySQL database using MySQL Workbench. The database stores user accounts, nutritional goals, dietary preferences, food and water logs, recipes, meal recommendations, security information, and admin settings.

**Documentation updated:** 3 December 2026. The verified local development database contains **31 tables**. An older teammate database may contain **28 tables** until the latest authentication migration is applied.

> **Important:** `git pull` downloads SQL files but **does not execute them or update the local MySQL schema**. Always back up databases containing valuable records before a migration. Do not rerun the base schema against a populated database.

## 1. Prerequisites

Before starting, ensure that you have installed:

- **MySQL Server 8.0**
- **MySQL Workbench**
- Access to the NutriWise GitHub repository

Download MySQL tools from the official website: https://dev.mysql.com/downloads/

Make sure your local MySQL server is running and that you can connect to it through MySQL Workbench.

## 2. Database Files

The repository's `backend/database/` folder contains the following SQL files. The two base files are named **without** a `.sql` filename extension; use **All Files** when opening them in MySQL Workbench if needed.

| File | Description | New tables |
|---|---|---:|
| `nutriwise_schema_updated` | Creates the original 19-table base schema; **contains destructive `DROP TABLE` statements**. Fresh database only. | 19 |
| `nutriwise_seed_data_updated` | Inserts illustrative food, recipe, allergen, and dietary preference records for development/testing. | 0 |
| `nutriwise_additions.sql` | Adds food allergen, password-reset, supported-nutrient and API-configuration data, plus alterations/indexes. | 4 |
| `nutriwise_roles.sql` | Adds role management; renames `user_profiles` to `user_details`. | 1 |
| `nutriwise_nutrient_phase2a.sql` | Adds nutrient definitions and historical food/food-log nutrient values. | 3 |
| `nutriwise_custom_nutrient_goals_phase2b5.sql` | Adds user-custom nutrient goals. | 1 |
| `nutriwise_token_version_phase2c8.sql` | Adds `users.token_version` for authentication token revocation. | 0 |
| `nutriwise_missing_auth_features.sql` | Adds `admin_notification_preferences`, `google_identities`, and `reset_code_attempts`. | 3 |
| **Current implementation** | **19 base tables plus 12 net additional tables.** | **31** |

`recipe_dietary_preferences` is already part of the base schema. A later script also includes it with `IF NOT EXISTS`; count this table once, not twice.

**Not yet part of the verified 31-table database:** `admin_notifications` and `content_flags`. These are part of the separate `nutriwise_actual_notifications.sql` integration that has not been applied to the verified database. The current ERD should show **31 tables, not 33**.

**Execution order on a new, disposable database:** base schema → sample data (optional) → additions → roles → nutrient Phase 2A → custom goals Phase 2B.5 → token version Phase 2C.8 → missing auth features. Existing databases need only unapplied migrations; see Section 6.

## 3. Setting Up the Database for the First Time

Follow these instructions **only** when you are starting with a new/disposable NutriWise database and do not have data that must be preserved.

### Step 1: Download the SQL Files

1. Open the NutriWise GitHub repository.
2. Navigate to the `backend/database/` folder.
3. Download `nutriwise_schema_updated` and `nutriwise_seed_data_updated`.
4. Keep the other migration SQL scripts available in the same project folder.

Alternatively, clone or pull the repository using Git.

### Step 2: Open MySQL Workbench

1. Launch MySQL Workbench.
2. Open your local MySQL connection (for example, `Local instance MySQL80`).
3. Enter your MySQL password if prompted.

### Step 3: Import the Database Schema

1. Select **File → Open SQL Script**.
2. Open `nutriwise_schema_updated` (choose **All Files** if required).
3. Click the lightning bolt icon to execute the entire script.
4. Wait for execution to complete.
5. Check the **Action Output** panel for errors.
6. In the **SCHEMAS** panel, right-click and choose **Refresh All**.

At this stage, the **base schema** contains 19 tables. Continue with the migrations in Step 5 to reach the verified **31-table** implementation.

The schema script creates and selects the database automatically. There is no need to manually create it beforehand.

You may see yellow warnings such as `1287 'utf8mb3' is deprecated`. These come from standard boilerplate lines in the script and can be ignored. Only red error icons need attention.

**Warning:** The schema file contains `DROP TABLE IF EXISTS` statements. It can delete existing data. **Do not use it to repair a teammate's 28-table database.**

### Step 4: Import the Sample Data

1. Select **File → Open SQL Script** again.
2. Open `nutriwise_seed_data_updated` (choose **All Files** if required).
3. Execute the entire script using the lightning bolt icon.
4. Check the Action Output panel for errors.

The seed script populates the database with demonstration records.

MySQL Workbench enables Safe Update Mode by default, which blocks some of the `UPDATE` statements in the seed script (Error 1175). The seed script therefore turns it off for the current session at the start and turns it back on after the `COMMIT`, so you normally do not need to do anything.

If you run the seed script in pieces, or Error 1175 still appears, execute the following in the same connection before rerunning:

```sql
SET SQL_SAFE_UPDATES = 0;
```

After the seed script finishes successfully, restore the setting:

```sql
SET SQL_SAFE_UPDATES = 1;
```

Only disable Safe Update Mode temporarily for this controlled development import.

If the seed script stops with an error partway through, run `ROLLBACK;` in the same connection before running it again, because the script runs inside a transaction.

### Step 5: Apply the later migrations

After the base schema and (optional) sample data, open and run these scripts **one at a time, in order**, using **File → Open SQL Script**:

1. `nutriwise_additions.sql`
2. `nutriwise_roles.sql`
3. `nutriwise_nutrient_phase2a.sql`
4. `nutriwise_custom_nutrient_goals_phase2b5.sql`
5. `nutriwise_token_version_phase2c8.sql`
6. `nutriwise_missing_auth_features.sql`

Check the Workbench **Action Output** after each script. Many migrations contain non-repeatable `ALTER TABLE` or index operations: do not repeatedly execute the whole sequence against a populated database. If any script fails, investigate the specific error before moving to the next.

When finished, run Section 4's table-count query. The target for this **specific 31-table schema** is **31**, not 19.

## 4. Verify the Database Setup

Open a new SQL tab and execute:

```sql
USE nutriwise;

SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'nutriwise'
AND table_type = 'BASE TABLE';
```

Expected result after all migrations: **31 tables**. A base-schema-only import contains **19 tables**, while a database missing the latest authentication migration may contain **28**.

Next, verify the sample records **if you imported the original development seed data and have not modified the sample records**:

```sql
SELECT 'Foods' AS table_name, COUNT(*) AS total
FROM foods
UNION ALL
SELECT 'Recipes', COUNT(*) FROM recipes
UNION ALL
SELECT 'Recipe Ingredients', COUNT(*) FROM recipe_ingredients
UNION ALL
SELECT 'Allergens', COUNT(*) FROM allergens
UNION ALL
SELECT 'Dietary Preferences', COUNT(*) FROM dietary_preferences
UNION ALL
SELECT 'Recipe Allergens', COUNT(*) FROM recipe_allergens
UNION ALL
SELECT 'Recipe Dietary Preferences', COUNT(*) FROM recipe_dietary_preferences;
```

Illustrative expected results for the original seed data (subsequent changes can alter these counts):

| Table | Expected Records |
|---|---:|
| Foods | 9 |
| Recipes | 7 |
| Recipe Ingredients | 19 |
| Allergens | 6 |
| Dietary Preferences | 3 |
| Recipe Allergens | 4 |
| Recipe Dietary Preferences | 10 |

If these counts match in a fresh, otherwise unchanged seed-data installation, the sample-data import has completed as expected. Data counts can legitimately differ in actively used local databases.

### Verify the complete 31-table schema

To see the exact table names in alphabetical order:

```sql
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'nutriwise'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;
```

The current 31 table names are:

```text
admin_notification_preferences  allergens                    api_configs
 audit_logs                    dietary_preferences           favourite_meals
 favourite_recipes             food_allergens                food_log_nutrient_values
 food_logs                     food_nutrient_values          foods
 google_identities             notification_settings        nutrient_definitions
 nutrition_goals               password_reset_tokens        recipe_allergens
 recipe_dietary_preferences    recipe_ingredients           recipes
 recommendations               reset_code_attempts          roles
 supported_nutrients           user_allergies               user_custom_nutrient_goals
 user_details                  user_dietary_preferences      users
 water_logs
```

The above listing documents the verified local development schema, not a promise that other developers' databases are automatically synchronized.

To check the three newer security/configuration tables:

```sql
SHOW TABLES LIKE 'admin_notification_preferences';
SHOW TABLES LIKE 'google_identities';
SHOW TABLES LIKE 'reset_code_attempts';
```

The optional notification-delivery tables (`admin_notifications` and `content_flags`) were **not found** in the verified local 31-table schema.

## 5. Verify the Recipe Nutritional Values

If your database still uses the original illustrative foods/recipes and has the corresponding columns, execute:

```sql
SELECT
    name,
    calories_kcal,
    protein_g,
    omega3_g,
    omega6_g,
    allergen_review_status
FROM nutriwise.recipes
ORDER BY name;
```

Expected demonstration values from the original seed dataset (these may differ after users or developers modify the recipes):

| Recipe | Calories (kcal) | Protein (g) | Omega-3 (g) | Omega-6 (g) | Allergen Review |
|---|---:|---:|---:|---:|---|
| Banana Oatmeal | 361.30 | 12.930 | 0.107 | 1.730 | UNVERIFIED |
| Chicken Broccoli Plate | 300.00 | 50.100 | 0.210 | 1.095 | UNVERIFIED |
| Chicken Rice Bowl | 477.50 | 52.950 | 0.165 | 1.155 | UNVERIFIED |
| Egg Rice Bowl | 409.00 | 21.090 | NULL | NULL | UNVERIFIED |
| Mackerel Rice Bowl | 623.00 | 42.450 | 3.855 | 0.480 | UNVERIFIED |
| Salmon Rice Bowl | 542.00 | 36.450 | 3.105 | 0.405 | UNVERIFIED |
| Tofu Broccoli Bowl | 279.00 | 17.100 | 0.703 | 3.380 | UNVERIFIED |

These nutritional values are calculated from the illustrative ingredient data.

**Note:** `NULL` means the nutritional value is unknown or unavailable, not zero. In the demonstration data, `Egg, Boiled` is deliberately left without omega-3 and omega-6 values, so the Egg Rice Bowl (the only recipe that uses it) has `NULL` omega totals. A recipe's omega total is `NULL` whenever any of its ingredients has an unknown value. This lets you test how the application handles incomplete nutrient data.

To check which foods have unknown omega values, execute:

```sql
SELECT name, omega3_g, omega6_g
FROM nutriwise.foods
WHERE omega3_g IS NULL OR omega6_g IS NULL;
```

Expected result: one row, `Egg, Boiled`.

To check the recipe allergen and dietary preference mappings, execute:

```sql
SELECT r.name,
  (SELECT GROUP_CONCAT(a.name ORDER BY a.name)
     FROM recipe_allergens ra
     JOIN allergens a ON a.allergen_id = ra.allergen_id
    WHERE ra.recipe_id = r.recipe_id) AS allergens,
  (SELECT GROUP_CONCAT(p.name ORDER BY p.name)
     FROM recipe_dietary_preferences rp
     JOIN dietary_preferences p ON p.preference_id = rp.preference_id
    WHERE rp.recipe_id = r.recipe_id) AS suits
FROM nutriwise.recipes r
ORDER BY r.name;
```

Expected results:

| Recipe | Recorded Allergens | Suits Preferences |
|---|---|---|
| Banana Oatmeal | NULL | Pescatarian, Vegan, Vegetarian |
| Chicken Broccoli Plate | NULL | NULL |
| Chicken Rice Bowl | NULL | NULL |
| Egg Rice Bowl | Egg | Pescatarian, Vegetarian |
| Mackerel Rice Bowl | Fish | Pescatarian |
| Salmon Rice Bowl | Fish | Pescatarian |
| Tofu Broccoli Bowl | Soy | Pescatarian, Vegan, Vegetarian |

## 6. Updating an Existing NutriWise Database

**Do not drop the database or rerun `nutriwise_schema_updated` when preserving existing records.** Back up first. Apply only the unapplied migrations in Section 2, and make sure the current schema matches the prerequisites of each migration.

### Typical case: teammate currently has 28 tables

The checked-in SQL files in an older `main` snapshot accounted for **28** distinct tables. The three additional tables in `nutriwise_missing_auth_features.sql` are why one local database had **31** while a teammate still had **28**.

1. Pull the approved merged branch that includes `backend/database/nutriwise_missing_auth_features.sql`.
2. In MySQL Workbench, select the correct MySQL connection and execute:

```sql
USE nutriwise;
SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'nutriwise' AND table_type = 'BASE TABLE';
```

3. Back up your local `nutriwise` database using Workbench **Server → Data Export**, including schema and data if you need to preserve both.
4. Confirm prerequisite tables already exist:

```sql
SHOW TABLES LIKE 'users';
SHOW TABLES LIKE 'password_reset_tokens';
SHOW TABLES LIKE 'api_configs';
SHOW TABLES LIKE 'roles';
```

5. If these prerequisites are present and the teammate database matches the expected 28-table schema, open **only** `nutriwise_missing_auth_features.sql` and execute it once.
6. Re-run the count and confirm that `admin_notification_preferences`, `google_identities`, and `reset_code_attempts` now exist. A matching 28-table database becomes a **31-table** database.

Do not assume every 28-table database has the same structure: compare actual table names and prior migrations if the results differ. `git pull` alone never creates MySQL tables.

### Earlier schema upgrades: keep existing data

Older development databases may also be missing `recipes.allergen_review_status` or the `recipe_dietary_preferences` table. The following **legacy instructions from the original README** are retained for reference. Prefer your team's approved SQL migrations whenever these changes are already covered, and **do not execute duplicate `ALTER TABLE` operations**.

First check whether the allergen review column exists:

```sql
USE nutriwise;
SHOW COLUMNS FROM recipes LIKE 'allergen_review_status';
```

If it exists, do not add it again. If it does not exist, and you have confirmed the table has the expected earlier structure and backed it up, the historical change was:

```sql
ALTER TABLE recipes
ADD COLUMN allergen_review_status
ENUM('UNVERIFIED', 'VERIFIED')
NOT NULL DEFAULT 'UNVERIFIED'
AFTER source;
```

The original README also documented this missing association table, but it is already created by the current base schema:

```sql
CREATE TABLE IF NOT EXISTS `recipe_dietary_preferences` (
  `recipe_id` bigint unsigned NOT NULL,
  `preference_id` int unsigned NOT NULL,
  PRIMARY KEY (`recipe_id`,`preference_id`),
  KEY `fk_recipe_pref_preference` (`preference_id`),
  CONSTRAINT `fk_recipe_pref_preference` FOREIGN KEY (`preference_id`) REFERENCES `dietary_preferences` (`preference_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_recipe_pref_recipe` FOREIGN KEY (`recipe_id`) REFERENCES `recipes` (`recipe_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

The illustrative seed script may be used to populate development examples when appropriate. Confirm whether records already exist and preserve any local modifications. A seed script is **not** a substitute for a controlled migration.

### Fresh reset is destructive—use only for disposable databases

If you explicitly want a **new** local development database and have backed up or discarded all existing data, the full fresh-install process in Section 3 is available. **Do not use a database reset to solve the 28-versus-31 problem.**

## 7. Database Structure

The verified NutriWise database contains **31 tables**:

| Category | Tables |
|---|---|
| Accounts and security | `users`, `roles`, `password_reset_tokens`, `google_identities`, `reset_code_attempts` |
| User details and goals | `user_details`, `nutrition_goals`, `user_custom_nutrient_goals` |
| Preferences and allergies | `dietary_preferences`, `user_dietary_preferences`, `allergens`, `user_allergies`, `food_allergens` |
| Foods and nutrients | `foods`, `nutrient_definitions`, `supported_nutrients`, `food_nutrient_values` |
| Intake tracking | `food_logs`, `food_log_nutrient_values`, `water_logs` |
| Recipes and favourites | `recipes`, `recipe_ingredients`, `recipe_allergens`, `recipe_dietary_preferences`, `favourite_recipes`, `favourite_meals` |
| Recommendations | `recommendations` |
| Administration and settings | `api_configs`, `admin_notification_preferences`, `notification_settings`, `audit_logs` |

### Important Relationships

- `users` stores account information and connects to authentication and user-specific records.
- `roles` stores role definitions and is associated with accounts.
- `user_details` stores additional user profile information. It replaced the older `user_profiles` name in the roles migration.
- `nutrition_goals` and `user_custom_nutrient_goals` store nutritional targets.
- `food_logs` and `water_logs` record food and water consumption.
- `food_log_nutrient_values` keeps nutrient values associated with logged food entries.
- `food_nutrient_values` and `nutrient_definitions` support custom food nutrients.
- `recipes` stores recipe information; `recipe_ingredients` links recipes to foods.
- `recipe_allergens` records known recipe-allergen associations.
- `recipe_dietary_preferences` records which dietary preferences a recipe is known to suit.
- `recommendations` stores user meal recommendations.
- `password_reset_tokens` and `reset_code_attempts` support password recovery.
- `google_identities` stores account links for Google authentication; it does **not** imply OAuth setup is complete.
- `admin_notification_preferences` stores admin toggle selections; it does **not** itself deliver alerts or weekly email summaries.
- `api_configs` stores provider configuration metadata, not API secrets or confirmation of a working external connection.

An updated **31-table ERD** belongs in the project's Preliminary Technical Documentation. The tables `admin_notifications` and `content_flags` are not part of this verified schema.

## 8. Notes for Backend Developers

The NutriWise backend uses FastAPI and SQLAlchemy to communicate with MySQL.

Backend developers should:

1. Configure the database connection using their local MySQL credentials.
2. Keep database passwords and connection strings in environment variables rather than committing them to GitHub.
3. Ensure ORM models and queries match the latest schema.
4. Use the sample foods and recipes to test API endpoints.
5. Implement proper authentication and authorisation for user-specific records.
6. Coordinate schema changes with the team before modifying shared database files.

Example database connection information:

```text
Host: localhost
Port: 3306
Database: nutriwise
Username: <your_local_mysql_username>
Password: <your_local_mysql_password>
```

Each developer should use their own local credentials.

### Allergen Handling

The `recipes` table contains:

```sql
allergen_review_status
ENUM('UNVERIFIED', 'VERIFIED')
```

All demonstration recipes are initially marked `UNVERIFIED`.

The current seed data records Fish for Salmon Rice Bowl and Mackerel Rice Bowl, Soy for Tofu Broccoli Bowl, and Egg for Egg Rice Bowl, but the allergen mappings are incomplete.

The recommendation engine must not interpret missing allergen records as evidence that a recipe is safe. Unverified recipes should be excluded from allergy-safe recommendations.

### Dietary Preference Handling

The `recipe_dietary_preferences` table links recipes to the dietary preferences they are known to suit (Vegetarian, Vegan, Pescatarian).

- A row means the recipe is known to suit that preference.
- No row means the recipe is **not known** to suit that preference, so it should not be shown to a user who has selected it.

This is the opposite of `recipe_allergens`, where the absence of a row means "unknown", not "safe". The schema has no preference hierarchy, so the seed data lists Pescatarian explicitly for the vegetarian and vegan recipes as well.

### Nutritional Data

The sample nutritional values are illustrative and intended for development testing. The omega-3 and omega-6 values in the seed data are rounded approximations per 100 g, not values from a validated nutrition database.

Recipe totals are calculated using ingredient quantities and the corresponding food nutritional values. They should not be treated as verified nutritional information.

Unknown omega-3 and omega-6 values are stored as `NULL`, never as zero. The application should display them as unavailable or incomplete.

### Authentication, email, and integration status

- Passwords are handled through the backend; **never** store plaintext passwords in the database or README.
- JWT-based session handling and related token-version database changes have been implemented.
- Password recovery was tested locally using Mailtrap **Email Sandbox**. This does not mean emails to real public recipients are enabled.
- Google Sign-In's server-side endpoint/table and UI integration were prepared, but Google OAuth configuration is still pending.
- External food/recipe API configuration can be stored in `api_configs`; a configured entry is **not** proof of successful live provider integration.
- Admin notification **preferences** are stored. The current 31-table schema does not include persistent actual notification messages or flagged-content records.
- Do not commit `backend/.env`, real API keys, SMTP credentials, database dumps, or real personal data to GitHub.

## 9. Troubleshooting

**Problem: The `nutriwise` database does not appear.**

Refresh the SCHEMAS panel. Check the Action Output panel to confirm that the schema script executed successfully.

**Problem: Yellow warnings such as `1287 'utf8mb3' is deprecated`.**

These are harmless warnings from standard boilerplate lines in the script. Only red error icons indicate a failure.

**Problem: Error 1054 — Unknown column `allergen_review_status`.**

Your database may still use the original schema. Check the current migrations and the legacy schema notes in Section 6 before applying changes.

**Problem: Error 1060 — Duplicate column name.**

The column already exists. Do not execute the `ALTER TABLE` statement again.

**Problem: Error 1146 — Table `nutriwise.recipe_dietary_preferences` doesn't exist.**

Your database was created from an older schema. Follow the non-destructive checks in Section 6; only reset a disposable database with all data safely backed up.

**Problem: Error 1175 — Safe Update Mode.**

Temporarily disable Safe Update Mode as explained in Section 3, then restore it afterwards. If the script already stopped partway through, run `ROLLBACK;` before running it again.

**Problem: Duplicate sample records appear.**

Avoid manually rerunning ordinary `INSERT` statements. Use the shared seed script and check for existing records before making corrections. Do not delete records that may be referenced by other tables.

**Problem: The backend cannot connect to MySQL.**

Verify that MySQL Server is running and that the host, port, username, password, and database name are correct.

**Problem: My teammate has 28 tables while I have 31.**

Pulling GitHub only updates files. Confirm the correct Git branch, compare the table names, back up the database, and apply the required `nutriwise_missing_auth_features.sql` migration as explained in Section 6. **Do not recreate the database.**

**Problem: `nutriwise_schema_updated` does not appear in the file picker.**

Choose **All Files** in MySQL Workbench. This base schema intentionally lacks a `.sql` filename extension.

**Problem: Table `user_profiles` does not exist.**

The newer roles migration renames it to `user_details`. Update old queries and diagrams rather than recreating the old table.

**Problem: A migration reports an existing column, table, or index.**

The migration may have been partially or fully applied. Inspect the database first; do not rerun the entire migration sequence blindly. Back up before making corrective changes.

**Problem: `admin_notifications` or `content_flags` are missing.**

That is expected in the verified **31-table** schema. They belong to a separate optional notification-delivery migration and are not created by the authentication migration.

**Problem: MySQL has 31 tables but Google login or real notifications do not work.**

A table's existence does not prove the corresponding service has been configured and verified. Check OAuth settings, SMTP provider configuration, application routes and feature-specific testing separately.

## 10. Important Development Guidelines

- Use a local or disposable development database for testing.
- Do not commit actual user data or database credentials to GitHub.
- Do not rerun the full schema against a database containing records you want to preserve.
- Coordinate database changes before modifying shared SQL files.
- Use migrations for future schema changes where existing data must be retained.
- Before announcing a schema count, verify it using `information_schema.tables` on the appropriate MySQL connection.
- Confirm the GitHub branch and migration files before asking teammates to synchronize databases.
- Do not treat demonstration nutritional values, allergen mappings or dietary preference mappings as clinically verified.

---

**NutriWise FYP — Database Setup Documentation**

This README is intended to help all team members reproduce the same **31-table** database structure and optional development sample data on their local machines, while retaining the original verification and nutrition-data guidance.
