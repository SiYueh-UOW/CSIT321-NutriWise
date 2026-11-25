from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import require_admin
from ..models import Role
from ..schemas import RoleOut

router = APIRouter(prefix="/admin", tags=["admin"], dependencies=[Depends(require_admin)])


@router.get("/roles", response_model=list[RoleOut])
def list_roles(db: Session = Depends(get_db)):
    """Starting point for the admin "user profiles" screens (#3-#7).
    Every route in this router is admin-only: the check happens on the server."""
    return [RoleOut(id=r.role_id, name=r.name, description=r.description,
                    access_type=r.access_type, status=r.status)
            for r in db.scalars(select(Role).order_by(Role.name))]
