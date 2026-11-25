# NutriWise — Database Setup Guide

This guide explains how to set up the NutriWise MySQL database locally using MySQL Workbench.

The database is used by the NutriWise application to store user accounts, nutritional goals, dietary preferences, food and water logs, recipes, and meal recommendations.

## 1. Prerequisites

Before starting, ensure that you have installed:

- **MySQL Server 8.0**
- **MySQL Workbench**
- Access to the NutriWise GitHub repository

Download MySQL tools from the official website: https://dev.mysql.com/downloads/

Make sure your local MySQL server is running and that you can connect to it through MySQL Workbench.

## 2. Database Files

The `backend/database/` folder contains two SQL files:

| File | Description |
|---|---|
| `nutriwise_schema.sql` | Creates the `nutriwise` database and its 19 tables, including primary keys, foreign keys, and constraints. |
| `nutriwise_seed_data.sql` | Inserts sample foods, recipes, ingredients, allergens, dietary preferences, and the recipe allergen and dietary preference mappings for development and testing. |

**Important:** Always execute the schema file before the seed-data file when setting up a fresh database. The seed file depends on the `recipe_dietary_preferences` table, so it will fail against an older schema that does not contain it.

## 3. Setting Up the Database for the First Time

Follow these instructions if you have not previously imported the NutriWise database.

### Step 1: Download the SQL Files

1. Open the NutriWise GitHub repository.
2. Navigate to the `database/` folder.
3. Download `nutriwise_schema.sql` and `nutriwise_seed_data.sql`.
4. Save both files to your computer.

Alternatively, clone or pull the repository using Git.

### Step 2: Open MySQL Workbench

1. Launch MySQL Workbench.
2. Open your local MySQL connection (for example, `Local instance MySQL80`).
3. Enter your MySQL password if prompted.

### Step 3: Import the Database Schema

1. Select **File → Open SQL Script**.
2. Open `nutriwise_schema.sql`.
3. Click the lightning bolt icon to execute the entire script.
4. Wait for execution to complete.
5. Check the **Action Output** panel for errors.
6. In the **SCHEMAS** panel, right-click and choose **Refresh All**.

You should now see the `nutriwise` database containing 19 tables.

The schema script creates and selects the database automatically. There is no need to manually create it beforehand.

You may see yellow warnings such as `1287 'utf8mb3' is deprecated`. These come from standard boilerplate lines in the script and can be ignored. Only red error icons need attention.

**Warning:** The schema file contains `DROP TABLE IF EXISTS` statements. Running it against an existing NutriWise database may delete tables and their records. Only execute it on a fresh or disposable development database.

### Step 4: Import the Sample Data

1. Select **File → Open SQL Script** again.
2. Open `nutriwise_seed_data.sql`.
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

## 4. Verify the Database Setup

Open a new SQL tab and execute:

```sql
USE nutriwise;

SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'nutriwise'
AND table_type = 'BASE TABLE';
```

Expected result: **19 tables**.

Next, verify the sample records:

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

Expected results for a fresh installation:

| Table | Expected Records |
|---|---:|
| Foods | 9 |
| Recipes | 7 |
| Recipe Ingredients | 19 |
| Allergens | 6 |
| Dietary Preferences | 3 |
| Recipe Allergens | 4 |
| Recipe Dietary Preferences | 10 |

If these counts match, the sample-data import has completed as expected.

## 5. Verify the Recipe Nutritional Values

Execute:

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

Expected demonstration values:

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

The schema has changed since the first version: it now has a `recipes.allergen_review_status` column and a `recipe_dietary_preferences` table.

### Recommended: drop and re-import

If your local database contains no data you want to keep (which is the case for most development databases), the simplest approach is to delete it and set it up again:

1. In MySQL Workbench, open a new SQL tab and execute:

```sql
DROP DATABASE IF EXISTS nutriwise;
```

2. Follow Section 3 from Step 3 (import the schema, then the seed data).
3. Run the checks in Sections 4 and 5.

### Alternative: keep your existing data

If you need to keep existing records, do **not** execute the schema file again, as it contains statements that delete existing tables. Instead, apply the changes below.

First, check whether the allergen review column exists:

```sql
USE nutriwise;

SHOW COLUMNS FROM recipes
LIKE 'allergen_review_status';
```

If the query returns a row, the column already exists. Skip the next statement.

If no row is returned, execute:

```sql
ALTER TABLE recipes
ADD COLUMN allergen_review_status
ENUM('UNVERIFIED', 'VERIFIED')
NOT NULL DEFAULT 'UNVERIFIED'
AFTER source;
```

Then create the recipe dietary preference table (safe to run more than once):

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

Afterwards, execute the latest `nutriwise_seed_data.sql` file to populate missing demonstration records, fill in the omega values of the sample foods, and update the recipe nutritional values.

The seed script is intended to avoid duplicating the same demonstration records during normal sequential imports. However, it is not a substitute for database-level uniqueness constraints or a formal migration system.

## 7. Database Structure

NutriWise contains 19 tables:

| Category | Tables |
|---|---|
| User Management | `users`, `user_profiles` |
| Nutritional Goals | `nutrition_goals` |
| Dietary Preferences | `dietary_preferences`, `user_dietary_preferences` |
| Allergies | `allergens`, `user_allergies` |
| Food Tracking | `foods`, `food_logs`, `water_logs` |
| Recipes | `recipes`, `recipe_ingredients`, `recipe_allergens`, `recipe_dietary_preferences` |
| Favourites | `favourite_recipes`, `favourite_meals` |
| Recommendations | `recommendations` |
| Notifications | `notification_settings` |
| Administration | `audit_logs` |

### Important Relationships

- `users` stores account information.
- `user_profiles` stores additional user details.
- `nutrition_goals` stores nutritional targets.
- `food_logs` records food consumption.
- `water_logs` records water consumption.
- `recipes` stores recipe information.
- `recipe_ingredients` connects recipes to foods.
- `recipe_allergens` records known recipe-allergen associations.
- `recipe_dietary_preferences` records which dietary preferences a recipe is known to suit.
- `recommendations` stores meal recommendations generated for users.

## 8. Notes for Backend Developers

The backend is expected to use FastAPI to communicate with MySQL.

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

## 9. Troubleshooting

**Problem: The `nutriwise` database does not appear.**

Refresh the SCHEMAS panel. Check the Action Output panel to confirm that the schema script executed successfully.

**Problem: Yellow warnings such as `1287 'utf8mb3' is deprecated`.**

These are harmless warnings from standard boilerplate lines in the script. Only red error icons indicate a failure.

**Problem: Error 1054 — Unknown column `allergen_review_status`.**

Your database may still use the original schema. Follow Section 6 to update it.

**Problem: Error 1060 — Duplicate column name.**

The column already exists. Do not execute the `ALTER TABLE` statement again.

**Problem: Error 1146 — Table `nutriwise.recipe_dietary_preferences` doesn't exist.**

Your database was created from an older schema. Follow Section 6 to update it, or drop the database and re-import both files.

**Problem: Error 1175 — Safe Update Mode.**

Temporarily disable Safe Update Mode as explained in Section 3, then restore it afterwards. If the script already stopped partway through, run `ROLLBACK;` before running it again.

**Problem: Duplicate sample records appear.**

Avoid manually rerunning ordinary `INSERT` statements. Use the shared seed script and check for existing records before making corrections. Do not delete records that may be referenced by other tables.

**Problem: The backend cannot connect to MySQL.**

Verify that MySQL Server is running and that the host, port, username, password, and database name are correct.

## 10. Important Development Guidelines

- Use a local or disposable development database for testing.
- Do not commit actual user data or database credentials to GitHub.
- Do not rerun the full schema against a database containing records you want to preserve.
- Coordinate database changes before modifying shared SQL files.
- Use migrations for future schema changes where existing data must be retained.
- Do not treat demonstration nutritional values, allergen mappings or dietary preference mappings as clinically verified.

---

**NutriWise FYP — Database Setup Documentation**

This README is intended to help all team members reproduce the same database structure and development sample data on their local machines.
