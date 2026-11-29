from fastapi import APIRouter, Depends
from sqlalchemy import text
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import require_user
from ..models import User
from ..timeutil import local_today
from .me import goals_out
from .custom_nutrient_goals import goals_for_day
from .summary import _logs, _custom_by_day
from ..recipe_custom_nutrients import attach_recipe_custom_nutrients

router = APIRouter(prefix="/recommendations", tags=["recommendations"])



def _read_recipes(db: Session, user_id: int):
    # Only global recipes and recipes created by this user may be returned.
    rows = db.execute(text("""
        SELECT recipe_id, name, description, instructions, servings,
               calories_kcal, protein_g, omega3_g, omega6_g,
               allergen_review_status
        FROM recipes
        -- An orphaned USER recipe is NOT a public recipe. MySQL's
        -- ON DELETE SET NULL clears its owner when the account is removed.
        WHERE user_id = :user_id
           OR (user_id IS NULL AND source IN ('ADMIN', 'API'))
        ORDER BY recipe_id
    """), {"user_id": user_id}).mappings().all()

    recipes = {}
    for row in rows:
        rid = int(row["recipe_id"])
        servings = int(row["servings"])
        if servings <= 0:
            continue
        recipes[rid] = {
            "recipe_id": rid,
            "name": row["name"],
            "description": row["description"],
            "instructions": row["instructions"],
            "servings": servings,
            # recipes table stores nutrition for the entire recipe.
            # The user chooses/compares one serving at a time.
            "calories_kcal": round(float(row["calories_kcal"]) / servings, 2),
            "protein_g": round(float(row["protein_g"]) / servings, 3),
            "omega3_g": (None if row["omega3_g"] is None
                         else round(float(row["omega3_g"]) / servings, 3)),
            "omega6_g": (None if row["omega6_g"] is None
                         else round(float(row["omega6_g"]) / servings, 3)),
            "allergen_review_status": row["allergen_review_status"],
            "allergens": [],
            "diets": [],
            "ingredients": [],
        }

    if not recipes:
        return recipes

    # Bulk loads avoid one SQL query per recipe.
    for row in db.execute(text("""
        SELECT ra.recipe_id, a.name
        FROM recipe_allergens ra JOIN allergens a ON a.allergen_id = ra.allergen_id
    """)).mappings():
        rec = recipes.get(int(row["recipe_id"]))
        if rec is not None:
            rec["allergens"].append(row["name"])

    for row in db.execute(text("""
        SELECT rp.recipe_id, p.name
        FROM recipe_dietary_preferences rp
        JOIN dietary_preferences p ON p.preference_id = rp.preference_id
    """)).mappings():
        rec = recipes.get(int(row["recipe_id"]))
        if rec is not None:
            rec["diets"].append(row["name"])

    for row in db.execute(text("""
        SELECT ri.recipe_id, ri.food_id, f.name AS food_name,
               ri.quantity, ri.unit, f.serving_unit
        FROM recipe_ingredients ri JOIN foods f ON f.food_id = ri.food_id
        ORDER BY ri.recipe_ingredient_id
    """)).mappings():
        rec = recipes.get(int(row["recipe_id"]))
        if rec is not None:
            rec["ingredients"].append({
                "food_id": int(row["food_id"]),
                "food_name": row["food_name"],
                "quantity": float(row["quantity"]),
                "unit": row["unit"],
            })

    attach_recipe_custom_nutrients(db, recipes)
    return recipes


@router.get("")
def get_recommendations(
    db: Session = Depends(get_db), user: User = Depends(require_user)
):
    """Recommend database recipes using saved goals, actual intake and safety filters."""
    today = local_today()
    goals = goals_out(db, user, today)
    logs = _logs(db, user, today, today)

    consumed_kcal = sum(float(entry.calories_kcal) for entry in logs)
    consumed_protein = sum(float(entry.protein_g) for entry in logs)
    # An unknown omega in the diary means the omega total is only a known subtotal.
    omega3_incomplete = any(entry.omega3_g is None for entry in logs)
    consumed_omega3 = sum(float(entry.omega3_g or 0) for entry in logs)

    remaining_kcal = max(0.0, float(goals.calories) - consumed_kcal)
    protein_gap = max(0.0, float(goals.protein_g) - consumed_protein)
    # When the saved goal has no omega-3 target, use the prototype's 1.6 g
    # target as a *temporary scoring reference*, not a clinical recommendation.
    omega3_reference = float(goals.omega3_g) if goals.omega3_g is not None else 1.6
    omega3_gap = max(0.0, omega3_reference - consumed_omega3)

    # Rank using only complete, historical food-log snapshots. Incomplete
    # nutrient coverage cannot establish a remaining target accurately.
    saved_custom_goals = [
        goal for goal in goals_for_day(db, user.user_id, today)
        if goal.target_amount is not None
    ]
    custom_intake = {
        nutrient.nutrient_id: nutrient
        for nutrient in _custom_by_day(db, logs).get(today, [])
    }
    custom_gaps = []
    usable_gaps = {}  # nutrient_id -> remaining amount, only when known > 0
    for goal in saved_custom_goals:
        recorded = custom_intake.get(goal.nutrient_id)
        complete = not logs or (
            recorded is not None and recorded.recorded_food_logs == len(logs)
        )
        amount = (0.0 if not logs else
                  (float(recorded.amount) if recorded is not None else None))
        remaining = (max(0.0, float(goal.target_amount) - amount)
                     if complete and amount is not None else None)
        custom_gaps.append({
            "nutrient_id": goal.nutrient_id,
            "code": goal.code,
            "name": goal.name,
            "unit": goal.unit,
            "target_amount": goal.target_amount,
            "consumed_amount": amount,
            "remaining_amount": remaining,
            "intake_complete": complete,
            "recorded_food_logs": (recorded.recorded_food_logs
                                   if recorded is not None else 0),
            "total_food_logs": len(logs),
        })
        if remaining is not None and remaining > 0:
            usable_gaps[goal.nutrient_id] = remaining

    diets = set(goals.diets)
    allergies = set(goals.allergies)
    candidates = _read_recipes(db, user.user_id)
    ranked = []

    for recipe in candidates.values():
        if not recipe["ingredients"]:
            continue  # Incomplete recipe record.
        if recipe["calories_kcal"] <= 0 or recipe["calories_kcal"] > remaining_kcal:
            continue
        if diets and not diets.issubset(set(recipe["diets"])):
            continue  # Don't assume an unlabelled recipe meets a dietary preference.

        if allergies:
            # Seeded recipes are UNVERIFIED; absence of a mapping is not proof
            # that an allergen is absent. Only reviewed recipes are eligible.
            if recipe["allergen_review_status"] != "VERIFIED":
                continue
            if allergies.intersection(recipe["allergens"]):
                continue

        protein_score = (min(recipe["protein_g"], protein_gap) / protein_gap
                         if protein_gap > 0 else 0.0)
        omega3 = recipe["omega3_g"]
        omega_score = (min(omega3, omega3_gap) / omega3_gap
                       if omega3 is not None and omega3_gap > 0 else 0.0)
        fit_score = max(0.0, 1 - abs(recipe["calories_kcal"] / remaining_kcal - 0.5) * 2)
        baseline_score = 0.4 * protein_score + 0.4 * omega_score + 0.2 * fit_score
        if usable_gaps:
            # Unknown recipe nutrients earn no credit, never an assumed zero
            # measurement. Reward proportionate coverage of configured gaps.
            custom_values = {
                nutrient["nutrient_id"]: nutrient["amount"]
                for nutrient in recipe["custom_nutrients"]
            }
            custom_score = sum(
                min(custom_values.get(nid) or 0.0, gap) / gap
                for nid, gap in usable_gaps.items()
            ) / len(usable_gaps)
            score = round(0.8 * baseline_score + 0.2 * custom_score, 4)
        else:
            # Preserve legacy ranking when no complete custom goal gaps exist.
            score = round(baseline_score, 4)
        omega3_rich = bool(omega3 is not None and omega3 >= 1.0 and omega3_gap > 0)

        reasons = [
            f"Fits your remaining {round(remaining_kcal)} kcal ({round(recipe['calories_kcal'])} kcal per serving)"
        ]
        if protein_gap > 0 and recipe["protein_g"] >= 10:
            reasons.append(f"Contributes {round(recipe['protein_g'])} g protein toward your remaining protein goal")
        if omega3_rich:
            reasons.append(f"Contains {omega3:.1f} g omega-3 per serving")
        if omega3 is None:
            reasons.append("Omega-3 content is not yet available for this recipe")
        if diets:
            reasons.append("Matches your saved dietary preferences")
        for nutrient in recipe["custom_nutrients"]:
            gap = usable_gaps.get(nutrient["nutrient_id"])
            amount = nutrient["amount"]
            if gap is not None and amount is not None and amount > 0:
                reason = (
                    f"Provides {amount:g} {nutrient['unit']} {nutrient['name']} "
                    "per serving toward your saved goal"
                )
                # Surface at least one custom goal match on the compact card,
                # which shows only the first two reasons.
                if not any("toward your saved goal" in text for text in reasons):
                    reasons.insert(1, reason)
                else:
                    reasons.append(reason)

        ranked.append({**recipe, "score": score, "omega3_rich": omega3_rich,
                       "reasons": reasons})

    ranked.sort(key=lambda r: (-r["score"], r["recipe_id"]))
    warnings = []
    if allergies:
        warnings.append("Only allergen-reviewed recipes are considered. Unverified recipes are excluded; always check ingredients and cross-contact risks.")
    elif any(r["allergen_review_status"] != "VERIFIED" for r in ranked):
        warnings.append("Some recipes have unverified allergen information; do not rely on these suggestions to manage food allergies.")
    if omega3_incomplete:
        warnings.append("Today's omega-3 total is incomplete because some logged foods have unknown omega-3 content.")
    if goals.omega3_g is None:
        warnings.append("The omega-3 ranking uses a provisional 1.6 g reference until a target is configured.")
    if any(not gap["intake_complete"] for gap in custom_gaps):
        warnings.append(
            "Some custom nutrient intake measurements are missing from today's "
            "food logs, so those goals are excluded from recommendation scoring."
        )

    return {
        "day": today,
        "remaining_calories_kcal": round(remaining_kcal, 2),
        "protein_gap_g": round(protein_gap, 3),
        "omega3_gap_g": round(omega3_gap, 3),
        "custom_nutrient_gaps": custom_gaps,
        "diets": sorted(diets),
        "allergies": sorted(allergies),
        "warnings": warnings,
        "recommendations": ranked,
    }
