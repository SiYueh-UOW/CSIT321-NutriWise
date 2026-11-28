"""Additive nutrient definition/value tables; does NOT modify fixed legacy nutrients.

Production tables are created only by the supplied SQL migration. The ORM
definitions also allow SQLite tests to create equivalent tables.
"""
from datetime import datetime
from decimal import Decimal

from sqlalchemy import BigInteger, Boolean, DateTime, ForeignKey, Integer, Numeric, String, func
from sqlalchemy.orm import Mapped, mapped_column

from .database import Base

BigInt = BigInteger().with_variant(Integer, "sqlite")


class NutrientDefinition(Base):
    __tablename__ = "nutrient_definitions"

    nutrient_id: Mapped[int] = mapped_column(BigInt, primary_key=True, autoincrement=True)
    code: Mapped[str] = mapped_column(String(64), nullable=False, unique=True)
    name: Mapped[str] = mapped_column(String(100), nullable=False, unique=True)
    unit: Mapped[str] = mapped_column(String(20), nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True, server_default="1")
    created_at: Mapped[datetime | None] = mapped_column(DateTime, server_default=func.now())
    updated_at: Mapped[datetime | None] = mapped_column(
        DateTime, server_default=func.now(), onupdate=func.now()
    )


class FoodNutrientValue(Base):
    __tablename__ = "food_nutrient_values"

    food_id: Mapped[int] = mapped_column(
        BigInt, ForeignKey("foods.food_id", ondelete="CASCADE"), primary_key=True
    )
    nutrient_id: Mapped[int] = mapped_column(
        BigInt, ForeignKey("nutrient_definitions.nutrient_id", ondelete="RESTRICT"), primary_key=True
    )
    amount: Mapped[Decimal] = mapped_column(Numeric(12, 4), nullable=False)


class FoodLogNutrientValue(Base):
    __tablename__ = "food_log_nutrient_values"

    food_log_id: Mapped[int] = mapped_column(
        BigInt, ForeignKey("food_logs.food_log_id", ondelete="CASCADE"), primary_key=True
    )
    nutrient_id: Mapped[int] = mapped_column(
        BigInt, ForeignKey("nutrient_definitions.nutrient_id", ondelete="RESTRICT"), primary_key=True
    )
    amount: Mapped[Decimal] = mapped_column(Numeric(12, 4), nullable=False)
