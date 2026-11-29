from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .routers import custom_nutrient_goals, admin, auth, food_logs, food_nutrient_values, foods, me, nutrient_definitions, recipes, recommendations, summary, water
from .system_error_audit import install_system_error_audit

app = FastAPI(title="NutriWise API", version="0.1.0")

# US#16: Log unexpected backend errors and HTTP 5xx responses to audit_logs.
# Register this middleware BEFORE CORS so browser clients still receive CORS
# headers on a generic 500 response. Ordinary 4xx responses are not audited.
install_system_error_audit(app)

# Development only: lets the Flutter web build (any localhost port) call the API.
# Before deploying, replace "*" with your real front-end origin(s).
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

for r in (auth.router, me.router, foods.router, food_logs.router, water.router, summary.router, recommendations.router, recipes.router, admin.router, nutrient_definitions.router, food_nutrient_values.router, custom_nutrient_goals.router):
    app.include_router(r)


@app.get("/health", tags=["meta"])
def health():
    return {"status": "ok"}
