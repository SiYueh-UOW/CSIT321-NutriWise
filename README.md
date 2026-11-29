# NutriWise — Diet & Nutrition Tracking Application

NutriWise is the CSIT321 Final Year Project (FYP) diet and nutrition application. The application uses **Flutter** for the user/admin interfaces, **FastAPI (Python)** for the REST API, and **MySQL** for persistent storage. A key project focus is tracking **omega-3 and omega-6**, alongside calories, protein, water intake and configurable nutrients.

> **Project status (30 November 2026):** The major API modules and Flutter integrations are present, and the application has been started successfully on a developer's Windows PC. This is a **development build awaiting full team functional/integration testing**, not a verified production release. Check the [known limitations](#known-limitations-and-work-to-complete).

## Project structure

```text
CSIT321-NutriWise/
├── backend/
│   ├── app/
│   │   ├── routers/                 # REST API endpoints
│   │   ├── config.py                # Environment-based configuration
│   │   ├── database.py              # SQLAlchemy connection/session
│   │   ├── models.py                # Core database models
│   │   ├── schemas.py               # Request/response data schemas
│   │   ├── security.py              # Password hashing and JWTs
│   │   ├── deps.py                  # Authentication/role dependencies
│   │   └── main.py                  # FastAPI application setup
│   ├── database/                    # SQL schema, seed files and migrations
│   ├── tests/                       # API/backend automated tests
│   ├── .env.example                 # Environment variable template
│   ├── requirements.txt
│   ├── requirements-dev.txt
│   └── README.md                    # Detailed backend guide
├── frontend/
│   ├── lib/
│   │   ├── auth/                    # Login, signup and routing
│   │   ├── config/api_config.dart   # Shared API base URL
│   │   ├── screens/                 # User/admin UI screens
│   │   ├── services/                # HTTP API integrations
│   │   └── main.dart
│   └── pubspec.yaml
└── README.md                        # You are here
```

## Prerequisites

- **Git** and **VS Code** (recommended).
- **Python** and the packages in `backend/requirements.txt`.
- **MySQL Server 8** and optionally **MySQL Workbench**.
- **Flutter SDK** with web/Chrome support (see `frontend/pubspec.yaml` for its Dart SDK constraint).
- A **local development MySQL database** with the NutriWise schema and migrations already applied, or an agreed team database setup. See [backend setup](backend/README.md#database-setup-and-migrations).

## Quick start (Windows PowerShell)

### 1. Get the team's agreed code revision

Clone the repository or pull the approved integration branch. The backend work was developed on `feature/backend-development`; **that branch may differ from `main` until merged**. Coordinate with the team before switching branches or merging.

```powershell
# After cloning or opening your existing local repository:
git status
git branch --show-current
```

### 2. Start the backend

From the project root:

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
Copy-Item .env.example .env
```

Edit `backend/.env` to set your own **working** MySQL `DATABASE_URL` and a strong `JWT_SECRET`. Do not commit this file. You need a migrated database before authenticated APIs will work.

```powershell
.\.venv\Scripts\python.exe -m uvicorn app.main:app --reload
```

If you already have a working virtual environment and `.env`, **keep them**; do not recreate or overwrite them. If the environment is in the project root instead of `backend/`, use `..\.venv\Scripts\python.exe` from the backend folder.

Backend URLs:

- API health: http://127.0.0.1:8000/health
- Swagger/OpenAPI: http://127.0.0.1:8000/docs

`/health` confirms the web process responds; it **does not establish that every database-backed feature works**. For database checks, see the backend README.

### 3. Start Flutter (second terminal)

From the project root:

```powershell
cd frontend
flutter pub get
flutter run -d chrome
```

On the **same Windows PC**, the default Flutter API address is `http://127.0.0.1:8000`, defined in `frontend/lib/config/api_config.dart`.

For an Android emulator, one possible command is:

```powershell
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

Use the **actual device ID** shown by `flutter devices`; `emulator-5554` is an example. A physical phone needs an API URL reachable over the network. **Do not use `127.0.0.1` on a separate device** to reach your PC.

## Main capabilities in the current source

| Area | What the project provides |
|---|---|
| Accounts | Registration, login, JWT authentication, password change and session revocation |
| Profiles & goals | Profile updates, dietary preferences, allergies, calorie/protein/water and custom nutrient goals |
| Food & water | Food search/manual entry, meal diary, food logs and water logs |
| Nutrition | Daily summary, omega-3/omega-6 totals, custom nutrient measurements and reports |
| Recipes | Library, user recipes, favourites and recipe-to-diary logging |
| Recommendations | Goal-/preference-aware recipe suggestions (subject to data and acceptance testing) |
| Administration | Account management, profiles, food/recipe records, nutrient definitions and activity summaries |

These are **implemented or wired in source**, not a claim that every user flow has passed acceptance testing. The exact available API routes and request formats are visible at `/docs`.

## Team testing and handover

Frontend and QA teammates should verify the **real API/database behaviour**, not only that screens render. Suggested acceptance areas are registration/login, profile/goals, food/water diary, nutrient calculations and missing values, recipes, recommendations, reports, admin permissions, password changes, and logout-all-sessions.

When reporting a defect, include: **feature/screen, steps to reproduce, expected result, actual result, HTTP status or error message, test account role, and relevant sanitized logs/screenshots**. Avoid sending passwords, JWTs, database dumps or personal data in issue reports.

Backend contributors can find test commands and the endpoint inventory in [backend/README.md](backend/README.md).

## Known limitations and work to complete

- **Full integration/functional acceptance** remains to be performed by the team. The developer reported that the local Flutter and FastAPI apps start, but this alone is not full verification.
- The **password-recovery / email reset flow** is not connected to a complete backend email-delivery/token workflow; don't present it as functional.
- Some **legacy duplicate Flutter screens** and **admin settings** (for example notification/external API configuration) may still be placeholders. Verify the active navigation paths.
- **Hosting/deployment**, HTTPS, managed database, backups, production secret management, CI/CD and production monitoring require additional work.
- An external food-data provider (for example **FatSecret**) is **not confirmed as integrated** in this source snapshot.
- Demonstration nutrient values, allergen tags and recipe metadata are **not clinically verified**. Unknown nutrient values must not be interpreted as zero.

## Security and collaboration

- Never commit `backend/.env`, real credentials, JWT tokens, secret keys, private exports or user data. `.env.example` contains **placeholders only**.
- **Don't publish shared development login passwords in a public README.** Obtain disposable test credentials directly from the team maintainer through a private channel, or register a local test user. An admin can be created locally with the CLI described in the backend README.
- Changes should be pushed to the appropriate feature branch and reviewed through a pull request before merging into the team integration branch.
- Keep this README and the backend API guide synchronized with route and database changes.

## Additional documentation

- [Backend setup, API and testing guide](backend/README.md)
- [Database notes already in the repository](backend/database/README.md) — **note:** parts of that older document refer to SQL filenames that differ from the current repository; use the actual checked-in files and the cautions in `backend/README.md`.
- [Flutter project notes](frontend/README.md)
