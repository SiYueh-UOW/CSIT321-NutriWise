# NutriWise Backend — Developer Setup and API Guide

**Stack:** Python · FastAPI · SQLAlchemy 2 · MySQL 8 · PyMySQL · Pydantic · JWT · pytest

This README documents the `backend/` code in the NutriWise project snapshot reviewed on **30 November 2026**. API modules exist for the major FYP features; **full end-to-end QA, a shared deployment, and production hardening remain separate tasks**.

> If you are new to the project, read the [main README](../README.md) for the whole-system startup instructions.

## 1. Directory guide

```text
backend/
├── app/
│   ├── main.py                   # FastAPI app, middleware, /health and router registration
│   ├── config.py                 # Settings loaded from .env/environment
│   ├── database.py               # SQLAlchemy engine, session factory and get_db
│   ├── models.py                 # User, food, log, recipe and core table models
│   ├── nutrient_models.py       # Custom nutrient definitions / measurement models
│   ├── custom_nutrient_goal_model.py
│   ├── audit_log_model.py
│   ├── schemas.py                # Pydantic request/response schemas
│   ├── security.py               # bcrypt password hashing, JWT creation/decoding
│   ├── deps.py                   # get_current_user, require_user, require_admin
│   ├── recipe_custom_nutrients.py
│   ├── system_error_audit.py     # Auditing unexpected server errors
│   ├── timeutil.py               # Application-local time/date handling
│   └── routers/
│       ├── auth.py               # Registration, login and session revocation
│       ├── me.py                 # Profile, password, goals and account deletion
│       ├── foods.py              # Food search and manual entry
│       ├── food_logs.py          # User diary records
│       ├── water.py              # Water logging
│       ├── summary.py            # Summary and daily reports
│       ├── recipes.py            # Library, favourites, CRUD and recipe logging
│       ├── recommendations.py    # Recipe suggestions
│       ├── admin.py              # Admin accounts/profiles/records/audit views
│       ├── nutrient_definitions.py
│       ├── food_nutrient_values.py
│       └── custom_nutrient_goals.py
├── database/                     # Base SQL, seed data and incremental migrations
├── tests/                        # pytest tests
├── .env.example                  # Configuration template (safe to commit)
├── .env                          # Local secrets (DO NOT COMMIT)
├── requirements.txt
├── requirements-dev.txt
├── create_admin.py               # First admin-account helper
├── seed_foods.py                # Optional illustrative sample-food loader
├── test_db.py                   # Simple database connectivity check
└── README.md
```

> `backend/database.py` is a **legacy compatibility import**. The actual SQLAlchemy setup is `backend/app/database.py`.

## 2. Prerequisites

- Python and Windows PowerShell (commands below assume Windows; adapt paths for other OSs).
- MySQL Server 8 and a configured `nutriwise` development schema.
- Git and the correct project branch; use the branch approved by the team.
- A separate environment for **test** data. Never point destructive tests at real user data.

## 3. Local backend installation (PowerShell)

Open a terminal in `C:\Projects\CSIT321-NutriWise\backend` or your own clone's `backend/` directory.

```powershell
# Run these only on a new checkout without an existing virtual environment:
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements-dev.txt

# Only if backend/.env does not already exist:
Copy-Item .env.example .env
```

`requirements-dev.txt` includes the runtime requirements and adds pytest/httpx. For runtime-only installation, use `requirements.txt` instead.

Edit `.env` using the example below. **Replace all placeholders with your own development values**; preserve a working `.env` if one already exists.

```dotenv
DATABASE_URL=mysql+pymysql://nutriwise_user:REPLACE_ME@127.0.0.1:3306/nutriwise
JWT_SECRET=REPLACE_WITH_LONG_RANDOM_VALUE
JWT_ALGORITHM=HS256
ACCESS_TOKEN_MINUTES=480
APP_TIMEZONE=Asia/Singapore
CORS_ORIGINS=
ALLOW_LOCALHOST_CORS=true
```

`DATABASE_URL` is parsed as a SQLAlchemy connection URL. Special characters in a MySQL username or password may need URL-encoding. The example doesn't create a MySQL account; set up appropriate database privileges separately. Use a dedicated development database user rather than the MySQL root account where practical.

For a random JWT secret, you can generate a value locally:

```powershell
python -c "import secrets; print(secrets.token_urlsafe(48))"
```

Copy that value to your **private** `.env` only. The built-in fallback strings in `app/config.py` are development defaults and **must not be used for deployment**.

Configuration behaviour:

| Setting | Purpose |
|---|---|
| `DATABASE_URL` | SQLAlchemy/PyMySQL MySQL connection |
| `JWT_SECRET` | Signing secret for API access tokens |
| `JWT_ALGORITHM` | Token signing algorithm; current default `HS256` |
| `ACCESS_TOKEN_MINUTES` | JWT expiry window (example: 480 minutes) |
| `APP_TIMEZONE` | Application-local dates, default `Asia/Singapore` |
| `CORS_ORIGINS` | Comma-separated allowed browser origins |
| `ALLOW_LOCALHOST_CORS` | Allow localhost/127.0.0.1 browser origins during development |

## 4. Database setup and migrations

The backend expects the **MySQL schema plus additive SQL changes**. Existing developers who already have working API/database access **must not rerun the entire SQL setup**.

The current checked-in files include:

| File | Purpose |
|---|---|
| `database/nutriwise_schema_updated` | Base schema for a **fresh/disposable** database; contains `DROP TABLE` statements |
| `database/nutriwise_seed_data_updated` | Optional illustrative seed data for a fresh schema |
| `database/nutriwise_additions.sql` | Additional tables, columns and indexes; includes **non-repeatable** alterations |
| `database/nutriwise_roles.sql` | Roles, user-role association and related changes; **run once** |
| `database/nutriwise_nutrient_phase2a.sql` | Custom nutrient definition/value tables |
| `database/nutriwise_custom_nutrient_goals_phase2b5.sql` | Effective-dated custom nutrient goal table; after Phase 2A |
| `database/nutriwise_token_version_phase2c8.sql` | Adds `users.token_version` for JWT revocation; **run once** |

**Important differences from older documentation:** the snapshot contains `nutriwise_schema_updated` and `nutriwise_seed_data_updated` **without `.sql` extensions**. An older `database/README.md` refers to differently named files and earlier table counts. Avoid following that old filename/table-count guidance literally.

For **a new, empty development database**, coordinate with the database maintainer to apply the base schema and required additive migrations in their dependency order, making a backup/checkpoint first. The SQL headers document prerequisites; `nutriwise_additions.sql` precedes `nutriwise_roles.sql`, Phase 2A precedes Phase 2B.5, and Phase 2C.8 comes after the `users` table is in place. Import the seed data only into an appropriate fresh/demo database. **Do not blindly replay all scripts against an established DB:** some `ALTER TABLE`, index creations and inserts are not idempotent.

**Never run the base schema or a full seed import against the team's populated database without a verified backup and explicit approval.** The base schema contains table drops.

Optional checks against an existing local DB, in MySQL Workbench:

```sql
USE nutriwise;
SHOW TABLES;
SHOW COLUMNS FROM users LIKE 'token_version';
SELECT name, access_type FROM roles;
```

The `token_version` column is required by the newer logout-all and change-password logic. A missing column can cause authentication to fail.

To test connectivity without changing records, run **from `backend/`**:

```powershell
.\.venv\Scripts\python.exe test_db.py
```

Expected success text: `Database connection succeeded.` This runs `SELECT 1` and is **not** a complete schema/feature test.

## 5. Start the API

```powershell
cd C:\Projects\CSIT321-NutriWise\backend
.\.venv\Scripts\python.exe -m uvicorn app.main:app --reload
```

If `.venv` is in the project root, use `..\.venv\Scripts\python.exe` instead.

- Health check: http://127.0.0.1:8000/health → `{"status":"ok"}`
- Interactive API docs: http://127.0.0.1:8000/docs
- OpenAPI schema: http://127.0.0.1:8000/openapi.json

Run Flutter in another terminal; the default API address is configured by `frontend/lib/config/api_config.dart`:

```powershell
cd C:\Projects\CSIT321-NutriWise\frontend
flutter pub get
flutter run -d chrome
```

To change its API address without editing source code:

```powershell
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

On a different device, use a reachable host and configure CORS/network access appropriately.

## 6. Authentication and API usage

- `POST /auth/register` creates a regular user; public registration **does not create administrators**.
- `POST /auth/login` returns an `access_token`, `token_type` and a user object with the role (`user` or `admin`).
- Protected APIs require an HTTP header: `Authorization: Bearer <access_token>`.
- The server validates the user and role from the DB for protected requests. A suspended account is blocked; role changes may invalidate current tokens.
- `POST /auth/logout-all` increments the account's token version and revokes **all previously issued access tokens for that user**. Changing the password also revokes older tokens.
- Flutter's local logout and backend logout-all are different behaviours; client-side logout alone does not revoke a JWT on other devices.

A sample non-secret registration request body:

```json
{
  "email": "new-user@example.com",
  "password": "CHOOSE_A_UNIQUE_DEV_PASSWORD",
  "full_name": "Example User"
}
```

Passwords must meet the backend's current validation (minimum 8 characters and the supported bcrypt byte limit). Use **disposable development credentials** and share them privately rather than committing passwords into this README or test screenshots.

To create a **new** local admin account after the `ADMIN` role exists:

```powershell
.\.venv\Scripts\python.exe create_admin.py admin@example.com
```

The script prompts for a password and refuses to overwrite an existing email. Do **not** run it using the email address of an existing team account.

### API status conventions

Successful requests generally return `200`, `201`, or `204` depending on the operation. Common failures include `401` (missing/invalid/expired token), `403` (role/permission or suspended account), `404` (missing/inaccessible record), `409` (conflict) and `422` (invalid input). Check the exact OpenAPI response and the returned JSON before filing a bug.

## 7. API endpoint inventory

The list below is based on the routers registered in `app/main.py`; routes may grow. **Swagger `/docs` is the source of truth for parameters and request schemas.**

| Domain | Method / path | Purpose / access |
|---|---|---|
| Meta | `GET /health` | Process health; public |
| Auth | `POST /auth/register` | Regular-user registration; public |
| Auth | `POST /auth/login` | Token login; public |
| Auth | `GET /users/me` | Current account; authenticated |
| Auth | `POST /auth/logout-all` | Revoke all account tokens; authenticated |
| Self-service | `GET /me/profile`, `PUT /me/profile` | Profile read/update; user |
| Self-service | `POST /me/change-password`, `DELETE /me` | Password change/account deletion; user |
| Goals | `GET /me/goals`, `PUT /me/goals` | Main nutrition goals; user |
| Custom goals | `GET /me/custom-nutrient-goals`, `PUT /me/custom-nutrient-goals` | Custom nutrient targets; user |
| Food catalogue | `GET /foods`, `POST /foods` | Food search and manual food creation |
| Diary | `GET /food-logs`, `POST /food-logs`, `PUT /food-logs/{log_id}`, `DELETE /food-logs/{log_id}` | Food logging; user |
| Water | `GET /water`, `POST /water`, `DELETE /water` | Day-level water records; user |
| Nutrition | `GET /summary` | Day summary with fixed and custom nutrients; user |
| Reports | `GET /reports/daily-totals` | Per-day totals for a date range; user |
| Recipes | `GET /recipes`, `GET /recipes/{recipe_id}` | Browse and inspect recipes; user |
| Recipes | `POST /recipes`, `PUT /recipes/{recipe_id}`, `DELETE /recipes/{recipe_id}` | Own recipe CRUD; user |
| Recipes | `POST /recipes/{recipe_id}/favourite`, `DELETE /recipes/{recipe_id}/favourite` | Save/unsave favourites; user |
| Recipes | `POST /recipes/{recipe_id}/log` | Log a recipe serving to diary; user |
| Recommendations | `GET /recommendations` | Goal-/preference-aware recipe suggestions; user |
| Admin | `GET /admin/dashboard`, `GET /admin/system-activity` | Dashboard/audit activity; admin |
| Admin users | `GET /admin/users`, `GET /admin/users/summary`, `GET /admin/users/{user_id}` | Account listing/details; admin |
| Admin users | `POST /admin/users`, `PATCH /admin/users/{user_id}`, `DELETE /admin/users/{user_id}` | Account CRUD; admin |
| Admin users | `POST /admin/users/{user_id}/suspend`, `POST /admin/users/{user_id}/reactivate` | Suspension management; admin |
| Admin profiles | `GET /admin/profiles`, `GET /admin/profiles/{user_id}`, `GET /admin/profiles/eligible-accounts` | User profile review; admin |
| Admin profiles | `POST /admin/profiles`, `PATCH /admin/profiles/{user_id}` | Profile administration; admin |
| Admin records | `GET/PATCH/DELETE /admin/food-records[/{food_id}]` | Food record review/edit/delete; admin |
| Admin records | `GET/PATCH/DELETE /admin/recipe-records[/{recipe_id}]` | Recipe record review/edit/delete; admin |
| Nutrients | `GET /admin/nutrients` | Fixed/custom nutrient summary; admin |
| Nutrients | `/admin/nutrient-definitions` and `/{nutrient_id}` | Manage custom nutrient definitions; admin |
| Nutrients | `GET/PUT /admin/food-nutrients/{food_id}` | Custom nutrient values for foods; admin |
| Meta | `GET /admin/roles` | Available roles; admin |

**Note:** The table abbreviates method variants for some admin routes. Use `/docs` to select the exact method and path. Endpoints not listed here should not be assumed to exist.

## 8. Nutrition and data-integrity rules

- Food nutrient quantities are defined per **default serving size** and **serving unit**. A log's nutrient amount is scaled using the recorded quantity relative to that food's default serving.
- Food logs save a **nutrient snapshot**, so later catalogue edits do not silently recalculate past logs.
- Recipe nutrition is exposed **per serving** while the recipe record can store a whole-recipe total.
- Omega-3/omega-6 values may be missing. **Unknown/null is not the same as measured zero.** Custom nutrient definitions and historical goals also preserve this distinction.
- The application uses `APP_TIMEZONE` for its local-day interpretation (default `Asia/Singapore`). Date-bound reports must be tested around day boundaries.
- Recipes displayed in the library are **not** automatic claims of allergy safety or dietary suitability. Recommendation filtering is separate, and data mappings require review.

## 9. Running automated tests

From `backend/` with development dependencies installed:

```powershell
.\.venv\Scripts\python.exe -m pytest -q
```

To run only the lightweight consolidated route/CORS contract checks:

```powershell
.\.venv\Scripts\python.exe -m pytest tests/test_consolidated_config.py -q
```

The repository contains API, account/session, food/recipe, nutrient, report and audit tests. Several use an in-memory SQLite test engine, but **a passing unit suite is not a substitute for MySQL-backed integration testing**. Some test setups can require additional dependencies or environment preparation. This README does **not** assert that the full test suite has passed on another developer's machine.

Team QA handoff checklist:

- Register/log in; test both `USER` and `ADMIN` authorization.
- Check account suspension and token revocation (change password and logout-all).
- Add/edit/delete food logs; verify quantities, meals and MySQL persistence.
- Test water entries and report totals on multiple days.
- Test recipes (create/edit/delete, favourites, logging) and recommendations.
- Verify omega-3, omega-6 and custom nutrient math; verify **missing** versus **zero** values.
- Check that two users cannot modify each other's data.
- Verify admin account/profile/food/recipe operations and audit entries.
- Test error responses and browser networking from the actual Flutter device.

Report defects with steps, expected/actual results and **sanitized** error output. Never paste access tokens, passwords, personal records or `.env` content into issues.

## 10. Troubleshooting

| Symptom | What to check |
|---|---|
| `ModuleNotFoundError` / no `uvicorn` | Use the intended `.venv` Python; install `requirements.txt` or `requirements-dev.txt` |
| `Access denied for user` / DB connection failure | MySQL service, DB user permissions and the private `DATABASE_URL`; run `test_db.py` |
| `Unknown column users.token_version` | Confirm the Phase 2C.8 migration is applied **once**; don't blindly rerun it |
| `Role 'USER' is missing` | Verify `roles` table and the roles migration/seed state |
| API `/docs` works but Flutter cannot connect | Backend running? Correct `API_BASE_URL`? Browser CORS? Local firewall? |
| Another device cannot reach `127.0.0.1:8000` | That address is device-local; use a reachable address with appropriate server binding/network rules |
| `401` on a protected request | Login token missing, expired or revoked after password change/logout-all |
| `403` on a protected request | User/admin role mismatch or suspended account/role |
| SQL duplicate-column/index errors | Migration was already applied; check schema and backup before changes |
| Recipe/allergen result looks inconsistent | Check illustrative seed data and unverified mappings; do not assume missing allergens mean safe |
| Flutter `ApiConfig` not found | Ensure `frontend/lib/config/api_config.dart` is a sibling of `auth/`, `screens/` and `services/` |

## 11. Unfinished / out-of-scope-for-this-snapshot work

The checked-in routers **do not establish** a complete password-reset/email delivery workflow. Some legacy Flutter screens and administrative settings are placeholders. External food API integration (including FatSecret) is unconfirmed. Production hosting, HTTPS, secrets rotation, backups, CI/CD and full end-to-end acceptance tests still require team decisions and execution.

## 12. Maintainer checklist for changing backend behaviour

1. Update the relevant SQLAlchemy model/schema and create a **reviewed migration** if stored data changes.
2. Implement or modify the router and confirm the server-side authentication/authorization dependency.
3. Update the matching Flutter service contract where needed (`frontend/lib/services/`).
4. Add regression tests, including error paths and cross-account isolation.
5. Update this README and the Swagger/OpenAPI description if endpoints change.
6. Push changes to a feature branch and request review before merging.

**Security:** Keep `.env` and test data private, use a strong per-environment JWT secret, restrict production CORS to the deployed frontend origin, and do not expose a development MySQL instance on the public Internet.
