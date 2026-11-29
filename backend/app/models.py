"""SQLAlchemy models matching the nutriwise MySQL schema AFTER running
nutriwise_additions.sql and nutriwise_roles.sql. The tables already exist in
MySQL, so the app never creates them (only the tests do, on SQLite)."""
from datetime import date, datetime
from decimal import Decimal
from typing import Optional

from sqlalchemy import (
    BigInteger, Column, Date, DateTime, Enum, ForeignKey, Integer, Numeric,
    String, Table, UniqueConstraint, func,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .database import Base

# MySQL BIGINT UNSIGNED in production, plain INTEGER on SQLite (tests).
BigInt = BigInteger().with_variant(Integer, "sqlite")

MEALS = ("BREAKFAST", "LUNCH", "DINNER", "SNACK")

user_allergies = Table(
    "user_allergies", Base.metadata,
    Column("user_id", BigInt, ForeignKey("users.user_id", ondelete="CASCADE"), primary_key=True),
    Column("allergen_id", Integer, ForeignKey("allergens.allergen_id", ondelete="CASCADE"), primary_key=True),
)
user_dietary_preferences = Table(
    "user_dietary_preferences", Base.metadata,
    Column("user_id", BigInt, ForeignKey("users.user_id", ondelete="CASCADE"), primary_key=True),
    Column("preference_id", Integer, ForeignKey("dietary_preferences.preference_id", ondelete="CASCADE"), primary_key=True),
)
food_allergens = Table(
    "food_allergens", Base.metadata,
    Column("food_id", BigInt, ForeignKey("foods.food_id", ondelete="CASCADE"), primary_key=True),
    Column("allergen_id", Integer, ForeignKey("allergens.allergen_id", ondelete="CASCADE"), primary_key=True),
)


class Role(Base):
    """What the admin stories call a "user profile" (#3-#7)."""
    __tablename__ = "roles"

    role_id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    name: Mapped[str] = mapped_column(String(50), unique=True)
    description: Mapped[Optional[str]] = mapped_column(String(255))
    access_type: Mapped[str] = mapped_column(Enum("ADMIN", "USER", name="access_type"))
    status: Mapped[str] = mapped_column(
        Enum("ACTIVE", "SUSPENDED", name="role_status"), default="ACTIVE", server_default="ACTIVE")
    suspension_reason: Mapped[Optional[str]] = mapped_column(String(500))
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime, server_default=func.now())
    updated_at: Mapped[Optional[datetime]] = mapped_column(DateTime, server_default=func.now(), onupdate=func.now())


class User(Base):
    __tablename__ = "users"

    user_id: Mapped[int] = mapped_column(BigInt, primary_key=True, autoincrement=True)
    email: Mapped[str] = mapped_column(String(255), unique=True)
    password_hash: Mapped[str] = mapped_column(String(255))
    # Incremented whenever credentials are changed to revoke older JWTs.
    token_version: Mapped[int] = mapped_column(Integer, nullable=False, default=0, server_default="0")
    role_id: Mapped[int] = mapped_column(Integer, ForeignKey("roles.role_id"))
    account_status: Mapped[str] = mapped_column(
        Enum("ACTIVE", "SUSPENDED", name="account_status"), default="ACTIVE", server_default="ACTIVE")
    suspension_reason: Mapped[Optional[str]] = mapped_column(String(500))
    suspended_at: Mapped[Optional[datetime]] = mapped_column(DateTime)
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime, server_default=func.now())
    updated_at: Mapped[Optional[datetime]] = mapped_column(DateTime, server_default=func.now(), onupdate=func.now())

    role: Mapped["Role"] = relationship(lazy="joined")
    details: Mapped[Optional["UserDetails"]] = relationship(
        back_populates="user", cascade="all, delete-orphan", uselist=False)
    goals: Mapped[list["NutritionGoal"]] = relationship(cascade="all, delete-orphan")
    food_logs: Mapped[list["FoodLog"]] = relationship(cascade="all, delete-orphan")
    water_logs: Mapped[list["WaterLog"]] = relationship(cascade="all, delete-orphan")
    allergies: Mapped[list["Allergen"]] = relationship(secondary=user_allergies)
    diets: Mapped[list["DietaryPreference"]] = relationship(secondary=user_dietary_preferences)


class UserDetails(Base):
    """Personal info (was user_profiles before the rename)."""
    __tablename__ = "user_details"

    user_id: Mapped[int] = mapped_column(BigInt, ForeignKey("users.user_id", ondelete="CASCADE"), primary_key=True)
    display_name: Mapped[Optional[str]] = mapped_column(String(100))
    date_of_birth: Mapped[Optional[date]] = mapped_column(Date)
    gender: Mapped[Optional[str]] = mapped_column(String(30))
    height_cm: Mapped[Optional[Decimal]] = mapped_column(Numeric(5, 2))
    weight_kg: Mapped[Optional[Decimal]] = mapped_column(Numeric(5, 2))
    activity_level: Mapped[Optional[str]] = mapped_column(String(30))
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime, server_default=func.now())
    updated_at: Mapped[Optional[datetime]] = mapped_column(DateTime, server_default=func.now(), onupdate=func.now())

    user: Mapped["User"] = relationship(back_populates="details")


class NutritionGoal(Base):
    __tablename__ = "nutrition_goals"
    __table_args__ = (UniqueConstraint("user_id", "effective_from", name="uq_user_goal_date"),)

    goal_id: Mapped[int] = mapped_column(BigInt, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(BigInt, ForeignKey("users.user_id", ondelete="CASCADE"))
    calorie_goal_kcal: Mapped[Optional[Decimal]] = mapped_column(Numeric(8, 2))
    protein_goal_g: Mapped[Optional[Decimal]] = mapped_column(Numeric(8, 2))
    water_goal_ml: Mapped[Optional[int]] = mapped_column(Integer)
    omega3_goal_g: Mapped[Optional[Decimal]] = mapped_column(Numeric(8, 3))
    omega6_goal_g: Mapped[Optional[Decimal]] = mapped_column(Numeric(8, 3))
    effective_from: Mapped[date] = mapped_column(Date)
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime, server_default=func.now())
    updated_at: Mapped[Optional[datetime]] = mapped_column(DateTime, server_default=func.now(), onupdate=func.now())


class Allergen(Base):
    __tablename__ = "allergens"
    allergen_id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    name: Mapped[str] = mapped_column(String(100), unique=True)


class DietaryPreference(Base):
    __tablename__ = "dietary_preferences"
    preference_id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    name: Mapped[str] = mapped_column(String(100), unique=True)


class Food(Base):
    """Nutrient values are for ONE default serving (default_serving_size serving_unit)."""
    __tablename__ = "foods"

    food_id: Mapped[int] = mapped_column(BigInt, primary_key=True, autoincrement=True)
    external_food_id: Mapped[Optional[str]] = mapped_column(String(255))
    name: Mapped[str] = mapped_column(String(255))
    brand: Mapped[Optional[str]] = mapped_column(String(255))
    source: Mapped[str] = mapped_column(Enum("API", "MANUAL", "ADMIN", name="food_source"))
    default_serving_size: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    serving_unit: Mapped[str] = mapped_column(String(30))
    calories_kcal: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    protein_g: Mapped[Decimal] = mapped_column(Numeric(10, 3))
    omega3_g: Mapped[Optional[Decimal]] = mapped_column(Numeric(10, 3))
    omega6_g: Mapped[Optional[Decimal]] = mapped_column(Numeric(10, 3))
    carbohydrates_g: Mapped[Optional[Decimal]] = mapped_column(Numeric(10, 3))
    fat_g: Mapped[Optional[Decimal]] = mapped_column(Numeric(10, 3))
    fibre_g: Mapped[Optional[Decimal]] = mapped_column(Numeric(10, 3))
    created_by_user_id: Mapped[Optional[int]] = mapped_column(BigInt, ForeignKey("users.user_id", ondelete="SET NULL"))
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime, server_default=func.now())
    updated_at: Mapped[Optional[datetime]] = mapped_column(DateTime, server_default=func.now(), onupdate=func.now())

    allergens: Mapped[list["Allergen"]] = relationship(secondary=food_allergens)


class FoodLog(Base):
    """Nutrients are a SNAPSHOT computed when the log is saved (see routers/food_logs.py)."""
    __tablename__ = "food_logs"

    food_log_id: Mapped[int] = mapped_column(BigInt, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(BigInt, ForeignKey("users.user_id", ondelete="CASCADE"))
    food_id: Mapped[Optional[int]] = mapped_column(BigInt, ForeignKey("foods.food_id", ondelete="SET NULL"))
    custom_food_name: Mapped[Optional[str]] = mapped_column(String(255))
    meal_type: Mapped[str] = mapped_column(Enum(*MEALS, name="meal_type"))
    quantity: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    serving_unit: Mapped[str] = mapped_column(String(30))
    calories_kcal: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    protein_g: Mapped[Decimal] = mapped_column(Numeric(10, 3))
    omega3_g: Mapped[Optional[Decimal]] = mapped_column(Numeric(10, 3))
    omega6_g: Mapped[Optional[Decimal]] = mapped_column(Numeric(10, 3))
    logged_at: Mapped[datetime] = mapped_column(DateTime)
    created_at: Mapped[Optional[datetime]] = mapped_column(DateTime, server_default=func.now())
    updated_at: Mapped[Optional[datetime]] = mapped_column(DateTime, server_default=func.now(), onupdate=func.now())

    food: Mapped[Optional["Food"]] = relationship()


class WaterLog(Base):
    __tablename__ = "water_logs"

    water_log_id: Mapped[int] = mapped_column(BigInt, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(BigInt, ForeignKey("users.user_id", ondelete="CASCADE"))
    amount_ml: Mapped[int] = mapped_column(Integer)
    logged_at: Mapped[datetime] = mapped_column(DateTime)
