# NutriWise — Diet & Nutrition Tracking Application

NutriWise is the CSIT321 Final Year Project (FYP) diet and nutrition application. It uses **Flutter** for user and administrator interfaces, **FastAPI (Python)** for its REST API, and **MySQL** for storage. A key feature is tracking **omega-3 and omega-6** alongside calories, protein, water, and other nutrients.

> **Documentation updated: 3 December 2026.** The Flutter/FastAPI/MySQL application runs locally, its API routes have appeared in Swagger, and Flutter analysis was reported with no errors after the frontend/backend merge. The developer verified **31 tables** in their local `nutriwise` MySQL database; this count is not automatically shared by Git. Password recovery was successfully tested with **Mailtrap Email Sandbox**. Google OAuth setup, real external food/recipe-provider integration, cloud deployment, and complete team acceptance testing remain outstanding. The later actual admin notification patch has **not** been applied to the confirmed 31-table database.

## Project layout

```text
CSIT321-NutriWise/
├── README.md                         # Team guide (this file)
├── backend/
│   ├── README.md                     # Detailed backend, migrations, API, testing
│   ├── .env.example                  # Configuration TEMPLATE; no real credentials
│   ├── .env                          # Private local secrets; DO NOT COMMIT
│   ├── requirements.txt
│   ├── requirements-dev.txt
│   ├── app/
│   │   ├── main.py                   # Registers FastAPI routers/middleware
│   │   ├── routers/                  # API routes
│   │   ├── models.py                 # Core SQLAlchemy tables
│   │   ├── schemas.py                # Data models
│   │   ├── security.py               # Password hashing/JWT
│   │   ├── notification_models.py    # Optional: only if later notification patch is installed
│   │   └── jobs/weekly_digest.py     # Optional: only if later notification patch is installed
│   ├── database/                     # Base SQL, migrations, database notes
│   └── tests/
└── frontend/
    ├── lib/
    │   ├── auth/                     # Login, registration, Google button
    │   ├── config/api_config.dart    # Central API base address
    │   ├── screens/                  # User/admin screens
    │   └── services/                 # FastAPI client methods
    ├── web/index.html                # Google OAuth metadata; client ID setup pending
    ├── pubspec.yaml
    └── pubspec.lock
```

## Before your first run

Install Git, Python, MySQL Server 8, the Flutter SDK, and Chrome. On Windows, VS Code and MySQL Workbench are recommended. **Each local MySQL database needs the required schema and migrations:** cloning/pulling GitHub source files does **not** run SQL scripts or share another developer's database contents.

**Verified database status:** the maintainer currently has **31 tables**. A teammate with **28 tables** must back up their database and apply `backend/database/nutriwise_missing_auth_features.sql` (if not already applied) to add `admin_notification_preferences`, `google_identities`, and `reset_code_attempts`. **Do not rerun the entire base schema on an existing database.** The later `admin_notifications` and `content_flags` tables are **not present** in the verified 31-table schema. See [database setup and migration order](backend/database/README.md).

Use the team-approved branch. Backend development originally took place on `feature/backend-development`; changes appear in `main` **only after the pull request has been merged**. Before switching branches or pulling, check for local modifications.

```powershell
git status
git fetch origin
git branch --show-current
# If the pull request is merged and you want the team-integrated version:
git switch main
git pull --ff-only origin main
```

If you are deliberately maintaining `feature/backend-development`, use that branch instead and confirm its status before pulling. **Do not reset, overwrite or discard local changes** when switching branches. If Git reports conflicts, resolve them before continuing.

## Local setup (Windows PowerShell)

### Backend (Terminal 1)

```powershell
cd C:\Projects\CSIT321-NutriWise\backend
# First-time setup only, if .venv does not exist:
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
# First-time only, if .env does not exist:
Copy-Item .env.example .env
```

Edit the **private** `backend/.env`: supply a valid `DATABASE_URL`, a strong `JWT_SECRET`, and any optional SMTP/Google settings. Preserve an existing working `.env` rather than overwriting it. If Google auth fails with `No module named requests`, install `requests` and ensure `requests>=2.32` is added to `backend/requirements.txt` and committed by the backend maintainer.

**Before starting the backend on a fresh/local DB**, apply the SQL scripts required for that database; see [Backend README — database migrations](backend/README.md#4-mysql-database-setup-and-migrations). Back up existing databases first.

```powershell
.\.venv\Scripts\python.exe -m uvicorn app.main:app --reload
```

If `.venv` is at the repository root instead, use `..\.venv\Scripts\python.exe` from the `backend` directory.

- FastAPI docs: <http://127.0.0.1:8000/docs>
- Health endpoint: <http://127.0.0.1:8000/health>

The health endpoint shows that the API process responds. It does **not** prove MySQL, SMTP, Google login, or notifications work.

### Flutter (Terminal 2)

```powershell
cd C:\Projects\CSIT321-NutriWise\frontend
flutter pub get
flutter analyze
flutter run -d chrome
```

The default local API is `http://127.0.0.1:8000` in `frontend/lib/config/api_config.dart`. To use another reachable FastAPI host:

```powershell
flutter run -d chrome --dart-define=API_BASE_URL=https://YOUR-SHARED-API-DOMAIN
```

`127.0.0.1` means **the current device**. Your teammate cannot reach the API running on your PC using that address from their own PC. For shared testing, use an appropriately secured and reachable deployment or coordinate network access.

## Feature overview

| Area | Code available | Additional setup / verification |
|---|---|---|
| Registration, login, roles, logout-all and password changes | Yes | Verify authorization and session revocation |
| Profiles, dietary preferences, goals | Yes | Test real MySQL persistence |
| Food and water logging, dashboard, omega-3/omega-6 | Yes | Validate calculations and missing nutrient values |
| Recipes, recommendations and nutrition reports | Yes | Full end-to-end QA still needed |
| Admin user and record management | Yes | Test with admin permissions |
| Forgot / verify code / reset password | Yes | **Mailtrap sandbox flow was verified locally**; each environment needs SMTP credentials |
| Google Sign-In (web) | Backend/Flutter code present | Google Cloud OAuth Web client and authorized origin **not yet configured** |
| Admin notification preferences | GET/PUT API and Flutter screen present | Preferences save to MySQL; **they do not themselves send alerts** |
| Actual admin alerts and inbox | **Optional later patch, not in verified 31-table setup** | Two additional tables (`admin_notifications`, `content_flags`) and supporting code/migration must be installed and verified separately |
| External API configuration | Config metadata can be saved | **Not** a FatSecret or other provider integration |
| Cloud deployment | No shared deployment confirmed | Hosting, TLS/HTTPS, backups and secure environment management remain |

## Optional later feature: Actual admin notifications — team handover

The separately prepared **Actual Admin Notifications** patch is designed to add a persistent admin inbox, unread bell, mark-read actions, registration alerts, suspicious-login alerts, content reports, server-error alerts, and an optional weekly digest job. **It is not part of the verified 31-table database.** The existing admin notification preferences screen only stores settings; it does not mean delivery is working. After this optional patch is installed, enabling a toggle **only opts the admin in to future events**. It does **not** create an alert immediately, and historical events are not backfilled.

Only if the team decides to install and verify this later patch:

1. Confirm the chosen branch includes the patch files `backend/app/routers/admin_notifications.py`, `frontend/lib/screens/admin/admin_notifications_screen.dart`, and `backend/database/nutriwise_actual_notifications.sql`. **These are not confirmed in the current `main` snapshot; do not expect them without merging the patch.**
2. Back up the database. Apply the reviewed missing-auth migration first if needed, and then the separately reviewed actual-notifications migration only if it is intentionally being installed. A `git pull` never executes migrations.
3. Verify `admin_notification_preferences`, `google_identities`, and `reset_code_attempts` in the 31-table database; **after installing the optional patch**, also verify `admin_notifications` and `content_flags`.
4. Only after code and database setup, start FastAPI and Flutter, sign in as an admin, and test the notification bell and alert creation with a disposable test account. Confirm actual runtime behaviour rather than relying on the existence of settings toggles.
5. Recipe-report UI and the food-report API/UI support should be verified against the installed patch, not assumed to exist in the base 31-table build.

**Notification limitations (if the optional patch is installed):** in-app alerts do not become browser/phone push notifications when Flutter is closed; weekly summary emails need SMTP **and** a separately scheduled weekly job. The [Backend README](backend/README.md) covers the current backend, and the patch-specific documentation should be followed when that feature is installed.

## Password recovery email: what is already verified

The backend implements `POST /auth/forgot-password`, `POST /auth/verify-reset-code` and `POST /auth/reset-password`. A developer successfully received a password-reset email in **Mailtrap Email Sandbox** and changed a password locally. New teammates still need private SMTP configuration in their own `.env` or access to an agreed shared backend.

**Mailtrap Sandbox captures mail inside Mailtrap; it does not deliver to real Gmail/Outlook recipients.** Real-world delivery requires a production email-sending provider and appropriate sender configuration. Do not share SMTP passwords or publish `.env` files.

## Google Sign-In: not configured yet

Google login uses `POST /auth/google` and `POST /auth/google/link`, but it requires a Google Cloud OAuth **Web application client ID**, an authorized origin, `GOOGLE_CLIENT_ID` in the backend environment, matching metadata in `frontend/web/index.html`, and the appropriate Flutter run parameters. Existing password accounts are **not auto-linked by email**; account linking requires an authenticated API request, and a dedicated Flutter linking screen is not yet included. See the [Backend README](backend/README.md) for the current configuration and API details.

## Team testing / bug reporting

Please test actual FastAPI requests and MySQL persistence, not only Flutter screen appearance. In your bug report, include the **feature, screen, steps, expected outcome, actual outcome, user role, HTTP status, and relevant redacted error log**. State whether your machine is using a local or shared database and which branch/commit is running. Never post passwords, tokens, database exports, secret keys, or private emails in tickets.

For a developer/tester checklist, see the [Backend README](backend/README.md).

## Security, collaboration and limits

- Do **not** commit `.env`, real credentials, JWT secrets, Mailtrap passwords, Google client secrets, private user data, or database exports. `.env.example` uses placeholders.
- Keep disposable development test credentials out of a public repository. Obtain them privately from the team maintainer.
- Merge frontend changes carefully so the team's original UI styling is preserved. The six-screen UI-preserving patch restores the original layouts while using the backend services.
- **Git branches contain code, not an automatically synchronized database.** Coordinate schema changes and migrations with the backend maintainer.
- Production hosting, audit/monitoring, abuse protection, SMTP delivery, scheduled jobs, HTTPS and functional acceptance are separate requirements; don't call the local build production-ready.

## Additional documentation

- [Backend installation, migrations, endpoints, notification delivery and testing](backend/README.md)
- [Database guide: 31-table schema, migration order and verification queries](backend/database/README.md).
- [Flutter notes](frontend/README.md)
