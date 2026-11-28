"""US#18 phase 2A: admin management of optional nutrient definitions.

These definitions are REAL MySQL rows, but until phase 2B they are *not*
connected to food values, food-log snapshots, goals, reports or user UI.
Never claim adding a definition instantly enables app-wide tracking.
"""
import re

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from ..audit_log_model import AuditLog
from ..database import get_db
from ..deps import require_admin
from ..models import User
from ..nutrient_models import NutrientDefinition

router = APIRouter(
    prefix="/admin/nutrient-definitions",
    tags=["admin nutrient configuration"],
    dependencies=[Depends(require_admin)],
)

# Units MUST NOT be edited after creation: historical amounts depend on them.
ALLOWED_UNITS = {"g", "mg", "mcg", "kcal", "ml", "IU"}
RESERVED_CODES = {
    "calories", "protein", "omega3", "omega6", "water",
    "fat", "carbohydrates", "fibre",
}
RESERVED_NAMES = {
    "calories", "protein", "omega-3", "omega-6", "water",
    "fat", "carbohydrates", "fibre",
}


class NutrientDefinitionCreate(BaseModel):
    name: str = Field(min_length=1, max_length=100)
    unit: str = Field(min_length=1, max_length=20)


class NutrientDefinitionUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=100)
    is_active: bool | None = None


class NutrientDefinitionOut(BaseModel):
    id: str
    name: str
    unit: str
    required: bool = False
    scope: str = "Custom definition — not tracked yet"
    configurable: bool = True
    active: bool
    code: str


def _out(record: NutrientDefinition) -> NutrientDefinitionOut:
    return NutrientDefinitionOut(
        id=f"custom:{record.nutrient_id}",
        name=record.name,
        unit=record.unit,
        active=record.is_active,
        code=record.code,
    )


def _valid_name(value: str) -> str:
    name = " ".join(value.split())
    if not name:
        raise HTTPException(422, "Nutrient name is required")
    if len(name) > 100:
        raise HTTPException(422, "Nutrient name must be at most 100 characters")
    if name.casefold() in RESERVED_NAMES:
        raise HTTPException(409, "This nutrient is already supported by NutriWise")
    return name


def _check_name(db: Session, name: str, exclude_id: int | None = None) -> None:
    stmt = select(NutrientDefinition.nutrient_id).where(
        func.lower(NutrientDefinition.name) == name.lower()
    )
    if exclude_id is not None:
        stmt = stmt.where(NutrientDefinition.nutrient_id != exclude_id)
    if db.scalar(stmt) is not None:
        raise HTTPException(409, "A nutrient definition with that name already exists")


def _audit(db: Session, actor: User, action: str, record: NutrientDefinition) -> None:
    # Same DB transaction as the record mutation. No nutrient measurements
    # or sensitive account data in this description.
    db.add(AuditLog(
        user_id=actor.user_id,
        action=action,
        entity_type="nutrient_definition",
        entity_id=record.nutrient_id,
        description=f"Nutrient definition #{record.nutrient_id} changed",
    ))


@router.get("", response_model=list[NutrientDefinitionOut])
def list_definitions(db: Session = Depends(get_db)):
    return [_out(record) for record in db.scalars(
        select(NutrientDefinition).order_by(NutrientDefinition.nutrient_id)
    ).all()]


@router.post("", response_model=NutrientDefinitionOut, status_code=status.HTTP_201_CREATED)
def create_definition(
    body: NutrientDefinitionCreate,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    name = _valid_name(body.name)
    if body.unit not in ALLOWED_UNITS:
        raise HTTPException(422, "Unit must be g, mg, mcg, kcal, ml or IU")
    code = re.sub(r"[^a-z0-9]+", "_", name.lower()).strip("_")
    if not code or len(code) > 64:
        raise HTTPException(422, "Use a nutrient name containing letters or digits (max code length 64)")
    if code in RESERVED_CODES:
        raise HTTPException(409, "This nutrient is already supported by NutriWise")
    _check_name(db, name)
    if db.scalar(select(NutrientDefinition.nutrient_id).where(
        NutrientDefinition.code == code
    )) is not None:
        raise HTTPException(409, "A nutrient with this identifier already exists")

    record = NutrientDefinition(name=name, code=code, unit=body.unit, is_active=True)
    try:
        db.add(record)
        db.flush()  # Get ID before creating the audit record.
        _audit(db, admin, "ADMIN_NUTRIENT_CREATED", record)
        db.commit()
        db.refresh(record)
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(409, "Conflicting nutrient definition") from exc
    except Exception:
        db.rollback()
        raise
    return _out(record)


@router.patch("/{nutrient_id}", response_model=NutrientDefinitionOut)
def update_definition(
    nutrient_id: int,
    body: NutrientDefinitionUpdate,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    if not body.model_fields_set:
        raise HTTPException(422, "Provide a field to change")
    if "name" in body.model_fields_set and body.name is None:
        raise HTTPException(422, "Name cannot be null")
    if "is_active" in body.model_fields_set and body.is_active is None:
        raise HTTPException(422, "is_active cannot be null")
    record = db.get(NutrientDefinition, nutrient_id)
    if record is None:
        raise HTTPException(404, "Nutrient definition not found")
    if "name" in body.model_fields_set:
        name = _valid_name(body.name)
        _check_name(db, name, exclude_id=record.nutrient_id)
        # Code never changes: historical values reference the stable ID.
        record.name = name
    if "is_active" in body.model_fields_set:
        record.is_active = body.is_active
    try:
        _audit(db, admin, "ADMIN_NUTRIENT_UPDATED", record)
        db.commit()
        db.refresh(record)
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(409, "Conflicting nutrient definition") from exc
    except Exception:
        db.rollback()
        raise
    return _out(record)
