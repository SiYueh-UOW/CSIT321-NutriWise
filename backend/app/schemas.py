from datetime import date, datetime
from typing import Literal, Optional

from pydantic import BaseModel, EmailStr, Field

MealType = Literal["BREAKFAST", "LUNCH", "DINNER", "SNACK"]


# ---------- auth ----------
class RegisterIn(BaseModel):
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)
    full_name: str = Field(min_length=1, max_length=100)


class LoginIn(BaseModel):
    email: str
    password: str


class UserOut(BaseModel):
    id: int
    email: str
    full_name: str
    role: Literal["admin", "user"]   # the role's access_type: which part of the app it opens
    role_name: str                   # e.g. "ADMIN", "USER", or an admin-created role
    suspended: bool = False


class TokenOut(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: UserOut


# ---------- profile / goals ----------
class ProfileOut(BaseModel):
    email: str
    display_name: Optional[str]
    height_cm: Optional[float]
    weight_kg: Optional[float]
    bmi: Optional[float]
    date_of_birth: Optional[date] = None
    age_years: Optional[int] = None


class ProfileIn(BaseModel):
    display_name: Optional[str] = Field(default=None, min_length=1, max_length=100)
    height_cm: Optional[float] = Field(default=None, gt=0, le=300, allow_inf_nan=False)
    weight_kg: Optional[float] = Field(default=None, gt=0, le=500, allow_inf_nan=False)
    date_of_birth: Optional[date] = None


class GoalsIn(BaseModel):
    calories: int = Field(gt=0, le=20000)
    protein_g: int = Field(gt=0, le=1000)
    water_ml: int = Field(gt=0, le=20000)
    diets: list[str] = []
    allergies: list[str] = []


class GoalsOut(BaseModel):
    calories: int
    protein_g: int
    water_ml: int
    omega3_g: Optional[float]
    omega6_g: Optional[float]
    diets: list[str]
    allergies: list[str]


# ---------- foods ----------
class FoodIn(BaseModel):
    """Manual entry (#35). Values are for `serving_size` `serving_unit` (default 100 g)."""
    name: str = Field(min_length=1, max_length=255)
    calories_kcal: float = Field(ge=0, le=99999999.99, allow_inf_nan=False)
    protein_g: float = Field(ge=0, le=9999999.999, allow_inf_nan=False)
    omega3_g: Optional[float] = Field(default=None, ge=0, le=9999999.999, allow_inf_nan=False)
    omega6_g: Optional[float] = Field(default=None, ge=0, le=9999999.999, allow_inf_nan=False)
    serving_size: float = Field(default=100, gt=0, le=99999999.99, allow_inf_nan=False)
    serving_unit: str = Field(default="g", min_length=1, max_length=30)


class FoodOut(BaseModel):
    id: int
    name: str
    brand: Optional[str]
    source: str
    default_serving_size: float
    serving_unit: str
    calories_kcal: float
    protein_g: float
    omega3_g: Optional[float]
    omega6_g: Optional[float]
    allergens: list[str]


# ---------- food logs ----------
class FoodLogIn(BaseModel):
    food_id: int
    quantity: float = Field(gt=0, description="Amount eaten, in the food's serving_unit")
    meal_type: MealType
    logged_at: Optional[datetime] = None   # local time; defaults to now


class FoodLogUpdate(BaseModel):
    quantity: Optional[float] = Field(default=None, gt=0)
    meal_type: Optional[MealType] = None


class FoodLogOut(BaseModel):
    id: int
    food_id: Optional[int]
    food_name: str
    meal_type: MealType
    quantity: float
    serving_unit: str
    calories_kcal: float
    protein_g: float
    omega3_g: float
    omega6_g: float
    logged_at: datetime


# ---------- water ----------
class WaterIn(BaseModel):
    amount_ml: int = Field(gt=0, le=5000)


class WaterEntryOut(BaseModel):
    id: int
    amount_ml: int
    logged_at: datetime


class WaterDayOut(BaseModel):
    day: date
    total_ml: int
    entries: list[WaterEntryOut]


# ---------- summary / reports ----------
class Contributor(BaseModel):
    food_name: str
    grams: float


class SummaryOut(BaseModel):
    day: date
    calories_kcal: float
    protein_g: float
    omega3_g: float
    omega6_g: float
    water_ml: int
    omega3_sources: list[Contributor]
    omega6_sources: list[Contributor]
    goals: GoalsOut


class DayTotals(BaseModel):
    day: date
    calories_kcal: float
    protein_g: float
    omega3_g: float
    omega6_g: float
    water_ml: int


# ---------- admin ----------
class RoleOut(BaseModel):
    id: int
    name: str
    description: Optional[str]
    access_type: str
    status: str
