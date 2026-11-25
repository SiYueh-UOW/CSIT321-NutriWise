"""Insert starter foods (values per 100 g) so food search has something to show.
Run once after the SQL scripts (safe to re-run; existing names are skipped):

    python seed_foods.py

Values are approximate sample data. Replace with your real food source later.
"""
from sqlalchemy import select

from app.database import SessionLocal
from app.models import Allergen, Food

# name, kcal, protein_g, omega3_g, omega6_g, allergens   (all per 100 g)
FOODS = [
    ('Salmon, baked', 208, 22, 2.2, 0.8, ['Fish']),
    ('Chicken breast, cooked', 165, 31, 0.03, 0.8, []),
    ('White rice, cooked', 130, 2.7, 0, 0.03, []),
    ('Egg, boiled', 155, 13, 0.1, 1.1, ['Eggs']),
    ('Banana', 89, 1.1, 0.03, 0.05, []),
    ('Oatmeal, cooked', 71, 2.5, 0.01, 0.4, ['Gluten']),
    ('Whole milk', 61, 3.2, 0.07, 0.1, ['Dairy']),
    ('Walnuts', 654, 15, 9.1, 38.1, ['Tree nuts']),
    ('Almonds', 579, 21, 0, 12.3, ['Tree nuts']),
    ('Avocado', 160, 2, 0.1, 1.7, []),
    ('Tofu, firm', 76, 8, 0.4, 1.2, ['Soy']),
    ('Broccoli, steamed', 35, 2.4, 0.1, 0.03, []),
    ('Whole wheat bread', 247, 13, 0.1, 0.9, ['Gluten']),
    ('Greek yogurt', 59, 10, 0.01, 0.03, ['Dairy']),
    ('Chia seeds', 486, 17, 17.8, 5.8, []),
    ('Sardines, canned', 208, 25, 1.4, 0.5, ['Fish']),
    ('Peanut butter', 588, 25, 0, 12, ['Peanuts']),
    ('Apple', 52, 0.3, 0, 0.04, []),
    ('Sweet potato, baked', 90, 2, 0, 0.01, []),
    ('Shrimp, cooked', 99, 24, 0.3, 0.03, ['Shellfish']),
]


def main() -> None:
    with SessionLocal() as db:
        allergens = {a.name: a for a in db.scalars(select(Allergen))}
        added = 0
        for name, kcal, protein, o3, o6, names in FOODS:
            if db.scalar(select(Food).where(Food.name == name)):
                continue
            food = Food(
                name=name, source="ADMIN", default_serving_size=100, serving_unit="g",
                calories_kcal=kcal, protein_g=protein, omega3_g=o3, omega6_g=o6)
            food.allergens = [allergens[n] for n in names if n in allergens]
            db.add(food)
            added += 1
        db.commit()
        print(f"Added {added} food(s); {len(FOODS) - added} already existed.")


if __name__ == "__main__":
    main()
