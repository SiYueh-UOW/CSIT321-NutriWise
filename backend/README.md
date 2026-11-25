# NutriWise API (FastAPI + SQLAlchemy + MySQL)

Put these files in your repo's `backend/` folder (next to `database/`).

## 1. Database (once)
Run in MySQL, in this order: your existing dump, then
`database/nutriwise_additions.sql`, then `database/nutriwise_roles.sql`.
(The API expects the tables AFTER both scripts: `roles`, `user_details`, `food_allergens`, ...)

## 2. Set up (PowerShell, in the backend folder)
    python -m venv .venv
    .venv\Scripts\Activate.ps1
    pip install -r requirements.txt
    copy .env.example .env        # then edit .env: MySQL password, JWT_SECRET (long random string)

## 3. Create the first admin
    python create_admin.py admin@nutriwise.app

## 3b. Add starter foods (optional but recommended)
    python seed_foods.py

## 4. Run
    uvicorn app.main:app --reload --host 0.0.0.0
Open http://localhost:8000/docs to try every endpoint (use the Authorize button with the login token).

## 5. Tests (no MySQL needed, uses SQLite in memory)
    pip install -r requirements-dev.txt
    pytest -q

## Endpoints in this version
| Area | Endpoint | Stories |
|---|---|---|
| Auth | POST /auth/register, POST /auth/login, GET /users/me | #1, #20, #22 |
| Profile | GET/PUT /me/profile, DELETE /me | #23-25 |
| Goals | GET/PUT /me/goals (calories, protein, water, diets, allergies) | #27-31 |
| Foods | GET /foods?q=, POST /foods | #26, #35 |
| Food logs | GET/POST /food-logs, PUT/DELETE /food-logs/{id} | #32-34, #37, #38 |
| Water | GET/POST/DELETE /water | #50, #51 |
| Dashboard | GET /summary?day= | #42-49 |
| Reports | GET /reports/daily-totals?start=&end= | #39, #67-74 |
| Admin | GET /admin/roles (admin only) | start of #3-7 |

## How roles work
Login returns `user.role` = "admin" or "user", taken from the role's `access_type` in the database.
Admin-only routes use `require_admin`; app-user routes use `require_user`. The checks run on the server
for every request and re-read the database, so suspending an account or a role blocks it immediately.

## Rules worth knowing
- Nutrients on `foods` are for ONE default serving. A log's nutrients are a snapshot:
  quantity / default_serving_size x the food's values (quantity is in the food's serving_unit).
- Times are stored as local (APP_TIMEZONE, default Asia/Singapore) naive datetimes, so "today" starts at local midnight.
- CORS is open (`*`) for development. Restrict it before deploying.

## Not built yet
Recipes, recommendations, favourites, meal-reminder settings, password reset, admin CRUD for
profiles/accounts/foods/recipes/nutrients/API config.
