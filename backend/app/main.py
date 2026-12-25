
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .config import settings
from .routers import account_recovery, admin_preferences, google_auth
from .routers import admin_password
from .routers import (custom_nutrient_goals,admin,auth,food_logs,food_nutrient_values,foods,me,nutrient_definitions,recipes,recommendations,summary,water,)
from .system_error_audit import install_system_error_audit

app = FastAPI(title="NutriWise API", version="0.1.0")

# US#16: Log unexpected backend errors and HTTP 5xx responses to audit_logs.
# Register this middleware BEFORE CORS so browser clients still receive CORS
# headers on a generic 500 response. Ordinary 4xx responses are not audited.
install_system_error_audit(app)

# Restrict browser origins to configured hosts and (optionally) localhost.
# For deployment set CORS_ORIGINS=https://your-frontend.example and
# ALLOW_LOCALHOST_CORS=false in .env; do not use wildcard origins.
allowed_origins = [
    origin.strip().rstrip("/")
    for origin in settings.cors_origins.split(",")
    if origin.strip()
]

local_origin_regex = (
    r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$"
    if settings.allow_localhost_cors
    else None
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=allowed_origins,
    allow_origin_regex=local_origin_regex,
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type", "Accept"],
)

# Core application routers
for r in (
    auth.router,
    me.router,
    foods.router,
    food_logs.router,
    water.router,
    summary.router,
    recommendations.router,
    recipes.router,
    admin.router,
    nutrient_definitions.router,
    food_nutrient_values.router,
    custom_nutrient_goals.router,
):
    app.include_router(r)

# Authentication, admin settings and Google authentication
for r in (
    account_recovery.router,
    admin_preferences.router,
    google_auth.router,
    admin_password.router,  # NEW: Admin Change Own Password
):
    app.include_router(r)


@app.get("/health", tags=["meta"])
def health():
    return {"status": "ok"}
