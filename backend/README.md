# NutriWise Backend — Setup, Database, API and Team Handover

**Technology:** Python · FastAPI · MySQL 8 · SQLAlchemy · PyMySQL · Pydantic · JWT · Flutter HTTP clients · pytest

**Updated 1 December 2026**, accounting for the Missing Features, UI-Preserved Integration, and Actual Admin Notifications patches. This document reflects the **combined source packages**, not a claim that every teammate has received or installed the latest notification patch. The developer reported successful local password recovery via Mailtrap and successful Flutter static analysis. A shared deployment and full MySQL-backed acceptance tests remain pending.

Read the [main project README](../README.md) for the whole-app quick start.

## 1. Relevant directory structure

```text
backend/
├── app/
│   ├── main.py                          # FastAPI + middleware/registered routers
│   ├── config.py                        # .env configuration
│   ├── database.py                      # SQLAlchemy engine and sessions
│   ├── models.py, schemas.py            # Core DB models and API schemas
│   ├── security.py, deps.py             # JWT, hashes, access control
│   ├── auth_support_models.py           # Reset codes, Google identity, admin preferences
│   ├── notification_models.py           # Admin inbox + content reports [later patch]
│   ├── notification_delivery.py         # Publish persisted admin alerts [later patch]
│   ├── system_error_audit.py            # 5xx audit and alerts [later patch]
│   ├── jobs/
│   │   └── weekly_digest.py             # Manual/cron weekly summary [later patch]
│   └── routers/
│       ├── auth.py, account_recovery.py, google_auth.py
│       ├── admin.py, admin_preferences.py
│       ├── admin_notifications.py       # [later patch]
│       ├── me.py, foods.py, food_logs.py, water.py, summary.py
│       ├── recipes.py, recommendations.py
│       └── ...                          # Nutrients/custom-goal routers
├── database/
│   ├── nutriwise_missing_auth_features.sql
│   ├── nutriwise_actual_notifications.sql # [later patch]
│   └── ...                              # Base schema and earlier migrations
├── tests/
│   ├── test_missing_feature_endpoints.py
│   ├── test_actual_admin_notifications.py # [later patch]
│   └── ...
├── .env.example                         # Template only
├── .env                                 # Private! Never commit
├── requirements.txt
├── requirements-dev.txt
└── README.md
```

> `backend/database.py` is a compatibility entry point; the main SQLAlchemy session setup is in `backend/app/database.py`. A `[later patch]` file does not exist on a teammate's computer until the notification patch has been installed **and** shared through Git.

## 2. Prerequisites and local environment

- Python, MySQL Server 8, and optionally MySQL Workbench; Windows PowerShell commands are given below.
- Check out the team's agreed Git branch. The backend work has been on `feature/backend-development`.
- Never run destructive setup on the populated team database. Back it up before migrations.

From `C:\Projects\CSIT321-NutriWise\backend` (or the matching path in your own clone):

```powershell
# New environment only:
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements-dev.txt
# New .env only; DO NOT overwrite existing .env:
Copy-Item .env.example .env
```

The Google backend route imports `google.auth.transport.requests`, which requires Python's **`requests`** package. If `backend/requirements.txt` on your branch does not yet include it, have the maintainer add `requests>=2.32` to that file and commit the dependency change. On an affected machine:

```powershell
.\.venv\Scripts\python.exe -m pip install requests
```

For a runtime-only setup use `requirements.txt` rather than `requirements-dev.txt`. If `.venv` is in the project root, replace ` .\.venv\Scripts\python.exe` with `..\.venv\Scripts\python.exe` in the commands below.

## 3. Private environment variables

In `backend/.env` (never commit this file), retain your existing DB connection and JWT secret. Example placeholders:

```dotenv
DATABASE_URL=mysql+pymysql://nutriwise_user:REPLACE_ME@127.0.0.1:3306/nutriwise
JWT_SECRET=REPLACE_WITH_LONG_RANDOM_VALUE
JWT_ALGORITHM=HS256
ACCESS_TOKEN_MINUTES=480
APP_TIMEZONE=Asia/Singapore
CORS_ORIGINS=
ALLOW_LOCALHOST_CORS=true

# Required for sending password-reset emails or weekly summary emails:
SMTP_HOST=sandbox.smtp.mailtrap.io
SMTP_PORT=587
SMTP_USERNAME=YOUR_SANDBOX_USERNAME
SMTP_PASSWORD=YOUR_SANDBOX_PASSWORD
SMTP_FROM_EMAIL=nutriwise@example.com

# Google OAuth Web Client ID, only after created in Google Cloud:
GOOGLE_CLIENT_ID=
```

The active code reads these settings via `app/config.py`. For Mailtrap, use the **exact host, port, username and password shown by your sandbox**; the example values are not credentials. `SMTP_PORT=587` uses STARTTLS; port 465 uses implicit TLS. When SMTP is missing, the forgot-password API returns HTTP **503** rather than pretending to send an email.

- `CORS_ORIGINS`: allowlisted browser app origins for deployment; don't use wildcard origins in production.
- `ALLOW_LOCALHOST_CORS=true`: useful for local Flutter Chrome testing; set appropriately for production.
- Secret values belong on the backend or cloud environment, never in Flutter code or an admin settings form.
- The Google **Web Client ID** is a public identifier; **do not put a client secret in Flutter**.

## 4. MySQL database setup and migrations

**Crucial for teammates:** `git pull` updates source files **only**. It does **not** change MySQL tables, insert test accounts, or copy data from somebody else's PC.

### Existing databases: incremental migration checklist

| SQL file | Why it exists | Guidance |
|---|---|---|
| `database/nutriwise_additions.sql` and `database/nutriwise_roles.sql` | Earlier base additions and roles | Prior setup, may not be idempotent |
| `database/nutriwise_nutrient_phase2a.sql` | Custom nutrients | After earlier base schema |
| `database/nutriwise_custom_nutrient_goals_phase2b5.sql` | Custom goals | After Phase 2A |
| `database/nutriwise_token_version_phase2c8.sql` | JWT `users.token_version` | Prior authentication migration; check before rerunning |
| `database/nutriwise_missing_auth_features.sql` | `admin_notification_preferences`, `google_identities`, `reset_code_attempts` | Needed for password recovery / Google / saved admin preferences |
| `database/nutriwise_actual_notifications.sql` | `admin_notifications`, `content_flags` | **Additional** migration for actual in-app admin alerts; only if using notification patch |

Existing `password_reset_tokens` and `api_configs` tables are reused by the missing-features patch. Both newer SQL files use `CREATE TABLE IF NOT EXISTS`, but **always check existing data and schema before running SQL**. Only the database owner/maintainer should apply a migration to a shared database. Do not rerun a base dump or seed against a populated database: `nutriwise_schema_updated` contains `DROP TABLE` statements.

For a **new empty MySQL development database**, follow the original base schema/seed instructions and apply only the required additive scripts in dependency order; do not assume the base schema alone matches the current code. Names of some original base files have **no `.sql` extension**.

### Safe verification queries (MySQL Workbench)

```sql
USE nutriwise;
SHOW COLUMNS FROM users LIKE 'token_version';
SHOW TABLES LIKE 'password_reset_tokens';
SHOW TABLES LIKE 'api_configs';
SHOW TABLES LIKE 'admin_notification_preferences';
SHOW TABLES LIKE 'google_identities';
SHOW TABLES LIKE 'reset_code_attempts';
SHOW TABLES LIKE 'admin_notifications';
SHOW TABLES LIKE 'content_flags';
```

If the last two tables are missing and the notification files exist, **back up the database** and ask the maintainer to apply `nutriwise_actual_notifications.sql`. If the earlier three tables are missing, apply the reviewed `nutriwise_missing_auth_features.sql` first. If you share a database someone already migrated, **do not repeat the migration**. Table existence is a useful check, not a substitute for checking permissions and column definitions.

Optional DB connectivity test from `backend/`:

```powershell
.\.venv\Scripts\python.exe test_db.py
```

## 5. Run FastAPI and Flutter

**Terminal 1 — FastAPI**

```powershell
cd C:\Projects\CSIT321-NutriWise\backend
.\.venv\Scripts\python.exe -m uvicorn app.main:app --reload
```

Expect `Application startup complete`. Swagger is at <http://127.0.0.1:8000/docs> and `/health` checks the API process, not the whole database.

**Terminal 2 — Flutter**

```powershell
cd C:\Projects\CSIT321-NutriWise\frontend
flutter pub get
flutter analyze
flutter run -d chrome
```

The Flutter service base URL is in `frontend/lib/config/api_config.dart`. Keep `lib/config/` as a **sibling** of `lib/auth/`, `lib/screens/` and `lib/services/` (not nested in `auth/`). A separate PC cannot reach your local API at `127.0.0.1`. Use `--dart-define=API_BASE_URL=...` with a correctly hosted/reachable API when needed.

## 6. Password recovery — tested locally with Mailtrap

### API endpoints

| Method / path | Purpose |
|---|---|
| `POST /auth/forgot-password` | Accepts account email; sends a six-digit code for an active account if SMTP configured |
| `POST /auth/verify-reset-code` | Validates email/code; returns a validation response |
| `POST /auth/reset-password` | Updates password with valid email/code; revokes older JWT sessions |

The code uses a **10-minute** expiry, **60-second** resend cooldown, **five invalid attempts** per code, single-use codes, and HMAC hashing of stored codes. Responses avoid revealing whether an unknown email address exists. Resetting a password increments `users.token_version`.

A developer has verified the Flutter reset flow with **Mailtrap Email Sandbox**. Mailtrap testing messages appear in the **sandbox inbox**, not the user's real Gmail/Outlook. For shared/public use, configure a verified real email-sending service and monitor delivery. Do not share SMTP credentials in Git or screenshots.

To test: use a **disposable user account**, request a reset, view the message in the Mailtrap sandbox, submit the six-digit code, set a new password, and verify the old password is rejected. Do not reset the shared team's main test accounts without coordination.

## 7. Google Sign-In (web)

The code provides `POST /auth/google` (Google ID-token login) and `POST /auth/google/link` (authenticated account linking). The backend verifies Google's ID token against `GOOGLE_CLIENT_ID` and does not blindly trust a client-supplied email.

**Google OAuth setup has not been confirmed completed for NutriWise.** Required actions:

1. In **Google Cloud Console → Google Auth Platform**, configure app branding/audience and create a **Web application** OAuth Client ID.
2. Add your Flutter development origin, for example `http://localhost:7357`, under **Authorized JavaScript origins**.
3. Add the client ID privately to `backend/.env` as `GOOGLE_CLIENT_ID=...` and restart FastAPI.
4. Add `<meta name="google-signin-client_id" content="YOUR_WEB_CLIENT_ID.apps.googleusercontent.com">` within `<head>` of `frontend/web/index.html`.
5. Start Flutter using the **same** client ID and authorized port:

   ```powershell
   flutter run -d chrome --web-hostname localhost --web-port 7357 --dart-define=GOOGLE_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com
   ```

6. Test with a new, allowed Google test account that is **not** an existing password-only NutriWise account. Add test users in Google Cloud if the current OAuth setup requires them.

If a Google email already belongs to a NutriWise password account, the code deliberately returns **HTTP 409** until that account is explicitly linked by an authenticated call to `POST /auth/google/link`. The dedicated account-linking Flutter screen and native-mobile Google configuration are **not** included.

## 8. Actual admin notifications

### Two different features

- **Preference storage:** `GET/PUT /admin/notification-preferences`, saved per administrator in `admin_notification_preferences`.
- **Actual notifications:** separate **Actual Admin Notifications** patch adds backend event publishing, `admin_notifications` + `content_flags` tables, and a Flutter admin bell/inbox.

A preference toggle is **not itself** a notification and does not replay past events. The teammate who only pulls Git code can see missing or broken notification functionality if the **notification patch wasn't pushed** or if their **local MySQL hasn't been migrated**.

### Event types and limitations

| Category | Trigger / scope |
|---|---|
| New user registrations | New successful account registrations (including first-time Google registrations once configured) |
| Suspicious activity | Five failed logins in ten minutes; **global**, not per user/IP |
| Flagged content | Users report a recipe from Flutter; food reports currently supported via API only |
| System errors | HTTP 5xx backend errors; notifications grouped for five-minute event window |
| Weekly summary | A job generates a summary for the most recently completed Monday–Sunday, for admins who opt in |

Other capabilities: admin inbox, unread count, mark one/all read, and admin moderation of reported content. Existing alerts remain when an admin disables a preference. The dashboard **polls every 30 seconds** while open; these are **in-app alerts**, not OS/browser push notifications when the app is closed.

### Actual admin notification endpoints

| Method / path | Function / access |
|---|---|
| `GET /admin/notifications` | Admin inbox (optionally unread only) |
| `GET /admin/notifications/unread-count` | Admin unread count |
| `PATCH /admin/notifications/{notification_id}/read` | Mark own notification read |
| `POST /admin/notifications/read-all` | Mark all own notifications read |
| `POST /content-flags` | Authenticated user reports a recipe or food |
| `GET /admin/content-flags` | Admin reviews open/resolved reports |
| `PATCH /admin/content-flags/{flag_id}/resolve` | Admin resolves a report |

**Verification:** Check files `app/routers/admin_notifications.py` and `database/nutriwise_actual_notifications.sql` exist, confirm both new MySQL tables, and confirm the above routes appear in `/docs`. If files are absent on the branch, ask the backend maintainer to install/push them. Don't assume just seeing the preference toggles means the alert system is active.

### Weekly summary scheduling

Enabling **Weekly summary** alone does **not** start a scheduled email service. To generate the summary manually:

```powershell
cd C:\Projects\CSIT321-NutriWise\backend
.\.venv\Scripts\python.exe -m app.jobs.weekly_digest
```

Schedule **one** job using Windows Task Scheduler (e.g. Mondays 09:00 Asia/Singapore) while the PC and database are available, or use one managed cron job in cloud deployment. The script creates an in-app weekly notification and optionally sends SMTP email for each opted-in admin. It tracks successfully sent email to avoid duplicates. With Mailtrap Sandbox, emails are visible **only in Mailtrap**. Do not run multiple concurrent schedulers for the same shared DB.

## 9. Other key API routes

The routers may evolve. **Swagger `/docs` is authoritative** for exact schemas, methods, parameter names and role requirements.

| Area | Routes / capabilities |
|---|---|
| Health | `GET /health` |
| Login / tokens | `POST /auth/register`, `POST /auth/login`, `POST /auth/logout-all`, `GET /users/me` |
| User self-service | `/me/profile`, `/me/change-password`, `/me`, `/me/goals`, `/me/custom-nutrient-goals` |
| Foods / diary | `/foods`, `/food-logs`, `/water`, `/summary`, `/reports/daily-totals` |
| Recipes / recommendations | `/recipes`, `/recipes/{recipe_id}/log`, `/recommendations` |
| Admin management | `/admin/users`, `/admin/profiles`, `/admin/food-records`, `/admin/recipe-records`, `/admin/dashboard`, `/admin/system-activity` |
| Custom nutrients | `/admin/nutrient-definitions`, `/admin/food-nutrients/{food_id}`, `/admin/nutrients` |
| Admin preferences | `GET/PUT /admin/notification-preferences` |
| External API settings | `GET /admin/external-api-config`, `PUT /admin/external-api-config/{service_name}` where service is `food` or `recipe` |

For protected endpoints, send `Authorization: Bearer <access_token>`. A user's role/status is checked by the backend; expected HTTP errors include `401` (auth), `403` (not authorized), `404` (missing/not visible), `409` (conflict), `422` (invalid request), `503` (unconfigured/unavailable external service).

**External API settings only store provider HTTPS URLs and the names of server-side API key environment variables.** They do **not** call/test a provider, store real API keys, or complete a FatSecret integration. External provider integration needs a separate confirmed decision and adapter.

## 10. Testing and QA handover

### Automated tests

From `backend/`, after installing `requirements-dev.txt`:

```powershell
.\.venv\Scripts\python.exe -m pytest -q
# Focused checks (if those later patch files are installed):
.\.venv\Scripts\python.exe -m pytest -q tests/test_missing_feature_endpoints.py
.\.venv\Scripts\python.exe -m pytest -q tests/test_actual_admin_notifications.py
```

Some tests were run in isolated SQLite with temporary dependency substitutes during patch creation; **that does not prove MySQL, SMTP, actual Google OAuth or Flutter works**. Teammates should do real feature and API integration tests locally or against a dedicated shared testing environment.

### Manual test handover

1. Confirm the correct Git branch/commit, project files, and all required local DB migrations.
2. Validate normal-user/admin login, authorization, account suspension, password change, logout-all and token revocation.
3. Validate food/water logging, nutrient snapshot accuracy, omega-3/omega-6 handling, recipes, recommendations and reports against MySQL.
4. Use a disposable account to verify forgot → received sandbox code → verify → reset → old login rejected.
5. If Google OAuth is configured, validate new Google registration, blocked unlinked existing email, and `/auth/google/link` only for authenticated accounts.
6. If notification patch is installed, turn on **New registrations**, register a **new** account, and inspect admin bell/inbox after the poll interval. Verify toggles turn off *future* notifications, report content, mark read, and test role isolation.
7. Verify weekly job separately; using preferences alone is not a scheduled task.
8. Record feature, reproducible steps, expected/actual behaviour, HTTP status, environment/commit ID and sanitized logs. Never include passwords, JWTs, SMTP credentials or private account data.

Development test-account credentials can be provided privately by the backend maintainer. Do **not** commit passwords to a public README.

## 11. Troubleshooting

| Symptom | Likely cause / action |
|---|---|
| `No module named 'requests'` on FastAPI startup | Install `requests`, and commit `requests>=2.32` in `requirements.txt` |
| API `/docs` loads but a new route is absent | Check backend patch files copied into `app/routers/`, `main.py` registration, and restarted server; pull correct branch |
| Notification toggles render but no alerts | Preferences only save settings; check **actual notification patch**, two new tables, user-triggered event and 30-second polling |
| Teammate pulled Git and their database lacks notification tables | Git cannot execute SQL; follow migration verification and apply safely on that teammate's own DB |
| MySQL `table doesn't exist` / `unknown column` | Required SQL migrations missing; inspect schema and coordinate with DB maintainer |
| Password reset HTTP 503 | SMTP settings missing/invalid or provider unavailable; verify `backend/.env` and provider sandbox |
| Password reset email not in real inbox | Mailtrap Sandbox captures emails within Mailtrap; it is not real delivery |
| Google sign-in HTTP 503 | `GOOGLE_CLIENT_ID` not configured in backend |
| Google browser origin error | Authorized JavaScript origin or Flutter `--web-port`/client ID mismatch |
| Google sign-in HTTP 409 | Existing password account requires explicit linking; email matching alone is intentionally blocked |
| Flutter `ApiConfig` undefined | `frontend/lib/config/api_config.dart` misplaced; it belongs directly inside `lib/config/` |
| Swagger works, Flutter can't connect | Ensure correct API base URL, browser origin/CORS, firewall and running backend |
| Developer sees alerts, teammate sees none | They likely use **different databases**, branches, migration levels or test accounts |
| Weekly summary toggle on but no weekly email | Weekly job needs **scheduler** and SMTP; sandbox does not deliver real email |

## 12. Release limitations and maintainer checklist

Not yet verified as complete: shared cloud deployment, real email-sending service, Google Cloud OAuth web configuration, food-provider integration, push notifications while app closed, scheduled weekly jobs in a shared environment, comprehensive functional/security testing, and production-grade throttling/monitoring. In particular, failed-login alert grouping is not a substitute for per-IP or per-account rate limiting.

When making backend changes: (1) review data/model changes and provide migration; (2) implement authenticated/authorized routers; (3) update Flutter service calls **without replacing teammates' styling**; (4) add tests; (5) update API/README; (6) commit source and SQL to the feature branch, push, and have teammates review. Keep secrets and database exports out of Git.
