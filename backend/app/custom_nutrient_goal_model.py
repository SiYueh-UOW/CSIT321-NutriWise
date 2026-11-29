"""Per-user, effective-dated targets for administrator-defined nutrients.

A NULL target_amount is a *clear-goal tombstone*, not a target of zero.
The MySQL table is created by the Phase 2B.5 SQL migration, never at startup.
"""
from datetime import date, datetime
from decimal import Decimal

from sqlalchemy import BigInteger, Date, DateTime, ForeignKey, Integer, Numeric, func
from sqlalchemy.orm import Mapped, mapped_column

from .database import Base

BigInt = BigInteger().with_variant(Integer, "sqlite")


class UserCustomNutrientGoal(Base):
    __tablename__ = "user_custom_nutrient_goals"

    user_id: Mapped[int] = mapped_column(
        BigInt, ForeignKey("users.user_id", ondelete="CASCADE"), primary_key=True
    )
    nutrient_id: Mapped[int] = mapped_column(
        BigInt, ForeignKey("nutrient_definitions.nutrient_id", ondelete="RESTRICT"),
        primary_key=True,
    )
    effective_from: Mapped[date] = mapped_column(Date, primary_key=True)
    target_amount: Mapped[Decimal | None] = mapped_column(Numeric(12, 4), nullable=True)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, server_default=func.now())
    updated_at: Mapped[datetime | None] = mapped_column(
        DateTime, server_default=func.now(), onupdate=func.now()
    )
