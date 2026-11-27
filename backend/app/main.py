from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .routers import admin, auth, food_logs, foods, me, recipes, recommendations, summary, water

app = FastAPI(title="NutriWise API", version="0.1.0")

# Development only: lets the Flutter web build (any localhost port) call the API.
# Before deploying, replace "*" with your real front-end origin(s).
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

for r in (auth.router, me.router, foods.router, food_logs.router, water.router, summary.router, recommendations.router, recipes.router, admin.router):
    app.include_router(r)


@app.get("/health", tags=["meta"])
def health():
    return {"status": "ok"}
