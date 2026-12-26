"""Admin-only self-service password change.

Unlike /me/change-password (restricted to USER), this route authorizes
ADMIN accounts and always updates the *authenticated* admin's own record.
"""

from fastapi import APIRouter, Depends, HTTPException, Response, status
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from ..audit_log_model import AuditLog
from ..database import get_db
from ..deps import require_admin
from ..models import User
from ..security import hash_password, verify_password

router = APIRouter(prefix="/admin/me", tags=["admin"])


class AdminChangePasswordIn(BaseModel):
    current_password: str = Field(min_length=1)
    new_password: str = Field(min_length=8, max_length=128)


@router.post("/change-password", status_code=status.HTTP_204_NO_CONTENT)
def change_admin_password(
    body: AdminChangePasswordIn,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    """Verify current secret, replace hash, and revoke ALL existing JWTs.

    No account ID is accepted from the client, preventing changes to any
    account other than the authenticated administrator's own account.
    Never include password values in audit records or API responses.
    """
    if not admin.password_hash or not verify_password(body.current_password, admin.password_hash):
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Current password is incorrect")
    if len(body.new_password.encode("utf-8")) > 72:
        raise HTTPException(
            status.HTTP_422_UNPROCESSABLE_ENTITY,
            "New password exceeds the supported 72-byte limit",
        )
    if verify_password(body.new_password, admin.password_hash):
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "New password must differ from the current password")

    admin.password_hash = hash_password(body.new_password)
    admin.token_version += 1
    db.add(AuditLog(
        user_id=admin.user_id,
        action="ADMIN_PASSWORD_CHANGED",
        entity_type="authentication",
        entity_id=admin.user_id,
        description="Administrator changed own password; sessions revoked",
    ))
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
