# NutriWise — Diet & Nutrition Tracking Application

NutriWise is the CSIT321 Final Year Project (FYP) diet and nutrition application. It uses **Flutter** for user and administrator interfaces, **FastAPI (Python)** for its REST API, and **MySQL** for storage. A key feature is tracking **omega-3 and omega-6** alongside calories, protein, water, and other nutrients.

> **Documentation updated: 1 December 2026.** The main application starts locally, its new API routes have appeared in Swagger, and Flutter analysis has been reported as passing. Password recovery has been tested successfully with **Mailtrap Email Sandbox** on one developer's machine. The **actual admin notification patch has been prepared**, but its installation, SQL migration, and GitHub availability on every teammate's checkout **have not been confirmed**. This is a development build; complete team acceptance testing and cloud deployment remain outstanding.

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
│   │   ├── notification_models.py    # If notification patch is installed
│   │   └── jobs/weekly_digest.py     # If notification patch is installed
│   ├── database/                     # Base SQL, migrations, database notes
│   └── tests/
└── frontend/
    ├── lib/
    │   ├── auth/                     # Login, registration, Google button
    │   ├── config/api_config.dart    # Central API base address
    │   ├── screens/                  # User/admin screens
    │   └── services/                 # FastAPI client methods
    ├── web/index.html                # Google OAuth web client ID metadata
    ├── pubspec.yaml
    └── pubspec.lock
```

## Before your first run

Install Git, Python, MySQL Server 8, the Flutter SDK, and Chrome. On Windows, VS Code and MySQL Workbench are recommended. **Each local MySQL database needs the required schema and migrations:** cloning/pulling GitHub source files does **not** run SQL scripts or share another developer's database contents.

Use your team's agreed branch. The backend work has been developed on `feature/backend-development`, which may not yet be merged to `main`. Before pulling, save or commit your local modifications.

```powershell
git status
git branch --show-current
git pull --ff-only origin feature/backend-development
```

Run the `git pull` command above only **while on** `feature/backend-development`. If you're on another branch, switch deliberately after checking your work; do not assume your checkout contains the same files.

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
| Actual admin alerts and inbox | Available in later **notification patch** | Check patch is installed, migrated, committed/pushed, and tested by each teammate |
| External API configuration | Config metadata can be saved | **Not** a FatSecret or other provider integration |
| Cloud deployment | No shared deployment confirmed | Hosting, TLS/HTTPS, backups and secure environment management remain |

## New: Admin notification system — essential team handover

The later **Actual Admin Notifications** patch adds a persistent admin inbox, unread bell, mark-read actions, registration alerts, suspicious-login alerts, content reports, server-error alerts, and an optional weekly digest job. Enabling a toggle **only opts the admin in to future events**. It does **not** create an alert immediately, and historical events are not backfilled.

For every team member:

1. Confirm the branch contains `backend/app/routers/admin_notifications.py`, `frontend/lib/screens/admin/admin_notifications_screen.dart`, and `backend/database/nutriwise_actual_notifications.sql`. **If missing, ask the backend maintainer to install and push the patch.**
2. If using **your own MySQL**, run the reviewed `nutriwise_missing_auth_features.sql` and `nutriwise_actual_notifications.sql` migrations in the correct order, but only if not already applied. A `git pull` never executes them. **If using one shared DB already migrated, do not apply them again.**
3. Confirm these tables exist: `admin_notification_preferences`, `admin_notifications`, `content_flags`, `google_identities`, `reset_code_attempts`.
4. Start FastAPI and Flutter, sign in as an admin, and look for the **notification bell on Admin Home**. Register a **new disposable test account** while registration alerts are enabled; wait up to 30 seconds for the bell to refresh.
5. For recipe reporting, use the user-facing **Report this recipe** action. Food reports currently have an API route but no equivalent UI button in this patch.

**Notification limitations:** in-app alerts do not become browser/phone push notifications when Flutter is closed; weekly summary emails need SMTP **and** a separately scheduled weekly job. See the [Backend README](backend/README.md#8-actual-admin-notifications) for verification SQL, routes, and job setup.

## Password recovery email: what is already verified

The backend implements `POST /auth/forgot-password`, `POST /auth/verify-reset-code` and `POST /auth/reset-password`. A developer successfully received a password-reset email in **Mailtrap Email Sandbox** and changed a password locally. New teammates still need private SMTP configuration in their own `.env` or access to an agreed shared backend.

**Mailtrap Sandbox captures mail inside Mailtrap; it does not deliver to real Gmail/Outlook recipients.** Real-world delivery requires a production email-sending provider and appropriate sender configuration. Do not share SMTP passwords or publish `.env` files.

## Google Sign-In: not configured yet

Google login uses `POST /auth/google` and `POST /auth/google/link`, but it requires a Google Cloud OAuth **Web application client ID**, an authorized origin, `GOOGLE_CLIENT_ID` in the backend environment, matching metadata in `frontend/web/index.html`, and the appropriate Flutter run parameters. Existing password accounts are **not auto-linked by email**; account linking requires an authenticated API request, and a dedicated Flutter linking screen is not yet included. Full setup is in the [backend README](backend/README.md#7-google-sign-in-web).

## Team testing / bug reporting

Please test actual FastAPI requests and MySQL persistence, not only Flutter screen appearance. In your bug report, include the **feature, screen, steps, expected outcome, actual outcome, user role, HTTP status, and relevant redacted error log**. State whether your machine is using a local or shared database and which branch/commit is running. Never post passwords, tokens, database exports, secret keys, or private emails in tickets.

For a developer/tester checklist, see the [backend README](backend/README.md#10-testing-and-qa-handover).

## Security, collaboration and limits

- Do **not** commit `.env`, real credentials, JWT secrets, Mailtrap passwords, Google client secrets, private user data, or database exports. `.env.example` uses placeholders.
- Keep disposable development test credentials out of a public repository. Obtain them privately from the team maintainer.
- Merge frontend changes carefully so the team's original UI styling is preserved. The six-screen UI-preserving patch restores the original layouts while using the backend services.
- **Git branches contain code, not an automatically synchronized database.** Coordinate schema changes and migrations with the backend maintainer.
- Production hosting, audit/monitoring, abuse protection, SMTP delivery, scheduled jobs, HTTPS and functional acceptance are separate requirements; don't call the local build production-ready.

## Additional documentation

- [Backend installation, migrations, endpoints, notification delivery and testing](backend/README.md)
- [Existing database-specific notes](backend/database/README.md) — check filenames against the files actually present; older notes may describe an earlier schema.
- [Flutter notes](frontend/README.md)
