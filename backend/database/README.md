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
| `nutriwise_schema.sql` | Creates the `nutriwise` database and its 18 tables, including primary keys, foreign keys, and constraints. |
| `nutriwise_seed_data.sql` | Inserts sample foods, recipes, ingredients, allergens, and dietary preferences for development and testing. |

**Important:** Always execute the schema file before the seed-data file when setting up a fresh database.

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
6. In the **SCHEMAS** panel, click the refresh icon.

You should now see the `nutriwise` database containing 18 tables.

The schema script creates and selects the database automatically. There is no need to manually create it beforehand.

**Warning:** The schema file contains `DROP TABLE IF EXISTS` statements. Running it against an existing NutriWise database may delete tables and their records. Only execute it on a fresh or disposable development database.

### Step 4: Import the Sample Data

1. Select **File → Open SQL Script** again.
2. Open `nutriwise_seed_data.sql`.
3. Execute the entire script using the lightning bolt icon.
4. Check the Action Output panel for errors.

The seed script populates the database with demonstration records.

If MySQL Workbench reports **Error 1175 (Safe Update Mode)**, execute the following in the same connection before rerunning the seed script:

```sql
SET SQL_SAFE_UPDATES = 0;
```

After the seed script finishes successfully, restore the setting:

```sql
SET SQL_SAFE_UPDATES = 1;
```

Only disable Safe Update Mode temporarily for this controlled development import.

## 4. Verify the Database Setup

Open a new SQL tab and execute:

```sql
USE nutriwise;

SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'nutriwise'
AND table_type = 'BASE TABLE';
```

Expected result: **18 tables**.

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
SELECT 'Recipe Allergens', COUNT(*) FROM recipe_allergens;
```

Expected results for a fresh installation:

| Table | Expected Records |
|---|---:|
| Foods | 8 |
| Recipes | 4 |
| Recipe Ingredients | 11 |
| Allergens | 6 |
| Dietary Preferences | 3 |
| Recipe Allergens | 2 |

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

| Recipe | Calories (kcal) | Protein (g) | Allergen Review |
|---|---:|---:|---|
| Banana Oatmeal | 361.30 | 12.930 | UNVERIFIED |
| Chicken Rice Bowl | 477.50 | 52.950 | UNVERIFIED |
| Salmon Rice Bowl | 542.00 | 36.450 | UNVERIFIED |
| Tofu Broccoli Bowl | 279.00 | 17.100 | UNVERIFIED |

These nutritional values are calculated from the illustrative ingredient data.

Omega-3 and omega-6 values may be `NULL` because some ingredients do not have complete nutritional information.

**Note:** `NULL` means the nutritional value is unknown or unavailable, not zero.

## 6. Updating an Existing NutriWise Database

If you previously imported the original schema, **do not execute the updated schema file again**, as it contains statements that may delete existing tables.

Instead, check whether the new allergen review column exists:

```sql
USE nutriwise;

SHOW COLUMNS FROM recipes
LIKE 'allergen_review_status';
```

If the query returns a row, the column already exists. Skip the next step.

If no row is returned, execute:

```sql
ALTER TABLE recipes
ADD COLUMN allergen_review_status
ENUM('UNVERIFIED', 'VERIFIED')
NOT NULL DEFAULT 'UNVERIFIED'
AFTER source;
```

This adds the new column without recreating the table.

Afterwards, execute the latest `nutriwise_seed_data.sql` file to populate missing demonstration records and update the recipe nutritional values.

If Error 1175 occurs, follow the Safe Update Mode instructions in Section 3.

The seed script is intended to avoid duplicating the same demonstration records during normal sequential imports. However, it is not a substitute for database-level uniqueness constraints or a formal migration system.

## 7. Database Structure

NutriWise contains 18 tables:

| Category | Tables |
|---|---|
| User Management | `users`, `user_profiles` |
| Nutritional Goals | `nutrition_goals` |
| Dietary Preferences | `dietary_preferences`, `user_dietary_preferences` |
| Allergies | `allergens`, `user_allergies` |
| Food Tracking | `foods`, `food_logs`, `water_logs` |
| Recipes | `recipes`, `recipe_ingredients`, `recipe_allergens` |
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

The current seed data records Fish for Salmon Rice Bowl and Soy for Tofu Broccoli Bowl, but the allergen mappings are incomplete.

The recommendation engine must not interpret missing allergen records as evidence that a recipe is safe. Unverified recipes should be excluded from allergy-safe recommendations.

### Nutritional Data

The sample nutritional values are illustrative and intended for development testing.

Recipe totals are calculated using ingredient quantities and the corresponding food nutritional values. They should not be treated as verified nutritional information.

## 9. Troubleshooting

**Problem: The `nutriwise` database does not appear.**

Refresh the SCHEMAS panel. Check the Action Output panel to confirm that the schema script executed successfully.

**Problem: Error 1054 — Unknown column `allergen_review_status`.**

Your database may still use the original schema. Follow Section 6 to add the missing column.

**Problem: Error 1060 — Duplicate column name.**

The column already exists. Do not execute the `ALTER TABLE` statement again.

**Problem: Error 1175 — Safe Update Mode.**

Temporarily disable Safe Update Mode as explained in Section 3, then restore it afterwards.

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
- Do not treat demonstration nutritional values or allergen mappings as clinically verified.

---

**NutriWise FYP — Database Setup Documentation**

This README is intended to help all team members reproduce the same database structure and development sample data on their local machines.
