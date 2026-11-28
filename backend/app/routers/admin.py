"""Administrator-only account management for NutriWise.

Routes are protected by require_admin at router level. This module does not
replace /auth/login or add a separate admin password store.

The current user_details table has no phone column; phone is intentionally
excluded until a schema migration is agreed with the team.
"""

from datetime import date, datetime, timedelta
from decimal import Decimal

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from pydantic import BaseModel, EmailStr, Field
from sqlalchemy import func, or_, select, text
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session, selectinload

from ..database import get_db
from ..deps import require_admin
from ..models import Food, FoodLog, Role, User, UserDetails
from ..nutrient_models import NutrientDefinition
from ..schemas import RoleOut
from ..security import hash_password

router = APIRouter(
    prefix="/admin", tags=["admin"], dependencies=[Depends(require_admin)]
)


class AdminCreateUserIn(BaseModel):
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)
    full_name: str = Field(min_length=1, max_length=100)
    role_id: int = Field(gt=0)


class AdminUpdateUserIn(BaseModel):
    email: EmailStr | None = None
    full_name: str | None = Field(default=None, min_length=1, max_length=100)
    role_id: int | None = Field(default=None, gt=0)


class AdminSuspendUserIn(BaseModel):
    reason: str = Field(default="", max_length=500)


class AdminUserOut(BaseModel):
    id: int
    email: str
    full_name: str
    role_id: int
    role_name: str
    role: str
    status: str
    suspended: bool
    suspension_reason: str | None = None
    created_at: datetime | None = None


class AdminUsersPage(BaseModel):
    items: list[AdminUserOut]
    total: int
    limit: int
    offset: int


class AdminUsersSummary(BaseModel):
    """Database-backed counts for the Registered Users dashboard.

    The account model has no last-seen timestamp, so this deliberately does not
    attempt to calculate an inactivity count.
    """
    total: int
    new_last_7_days: int
    suspended: int


class AdminRecentActivityOut(BaseModel):
    action: str
    entity_type: str | None = None
    description: str | None = None
    created_at: datetime | None = None


class AdminDashboardOut(BaseModel):
    total_users: int
    new_last_7_days: int
    active_accounts: int
    suspended_accounts: int
    food_records: int
    recipe_records: int
    recent_activity: list[AdminRecentActivityOut]


def _to_user_out(user: User) -> AdminUserOut:
    return AdminUserOut(
        id=user.user_id,
        email=user.email,
        full_name=user.details.display_name if user.details and user.details.display_name else "",
        role_id=user.role_id,
        role_name=user.role.name,
        role=user.role.access_type.lower(),
        status=user.account_status,
        suspended=user.account_status != "ACTIVE",
        suspension_reason=user.suspension_reason,
        created_at=user.created_at,
    )


def _lookup_user(db: Session, user_id: int) -> User:
    user = db.scalar(select(User).where(User.user_id == user_id).with_for_update())
    if user is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "User not found")
    return user


def _lookup_role(db: Session, role_id: int) -> Role:
    role = db.get(Role, role_id)
    if role is None or role.status != "ACTIVE":
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, "Choose an active role from /admin/roles")
    return role


def _ensure_not_last_admin(db: Session, target: User) -> None:
    """Keep at least one active administrator when removing admin access."""
    if target.role.access_type != "ADMIN" or target.account_status != "ACTIVE":
        return
    active_admins = db.scalar(
        select(func.count(User.user_id))
        .join(Role, Role.role_id == User.role_id)
        .where(User.account_status == "ACTIVE", Role.access_type == "ADMIN", Role.status == "ACTIVE")
    )
    if (active_admins or 0) <= 1:
        raise HTTPException(status.HTTP_409_CONFLICT, "Cannot remove the last active administrator")


def _commit(db: Session) -> None:
    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(status.HTTP_409_CONFLICT, "Conflicting account data or related records") from exc
    except Exception:
        db.rollback()
        raise


@router.get("/roles", response_model=list[RoleOut])
def list_roles(db: Session = Depends(get_db)):
    """Retains the existing admin-only roles endpoint."""
    return [
        RoleOut(
            id=r.role_id, name=r.name, description=r.description,
            access_type=r.access_type, status=r.status,
        )
        for r in db.scalars(select(Role).order_by(Role.name))
    ]


@router.get("/users", response_model=AdminUsersPage)
def list_users(
    q: str | None = Query(default=None, max_length=100),
    limit: int = Query(default=50, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    db: Session = Depends(get_db),
):
    """Search and paginate accounts; never return password hashes."""
    filters = []
    if q and q.strip():
        term = f"%{q.strip().lower()}%"
        filters.append(or_(func.lower(User.email).like(term), func.lower(UserDetails.display_name).like(term)))

    # Join user_details for searching names, including accounts without details.
    base = select(User).outerjoin(UserDetails, UserDetails.user_id == User.user_id)
    if filters:
        base = base.where(*filters)
    total = db.scalar(select(func.count()).select_from(base.order_by(None).subquery())) or 0
    users = db.scalars(
        base.options(selectinload(User.details))
        .order_by(User.user_id.desc())
        .offset(offset).limit(limit)
    ).all()
    return AdminUsersPage(
        items=[_to_user_out(u) for u in users],
        total=total, limit=limit, offset=offset,
    )


@router.get("/users/summary", response_model=AdminUsersSummary)
def registered_users_summary(db: Session = Depends(get_db)):
    """Exact aggregate counts from MySQL (not a paginated subset).

    NEW/7D is a rolling seven-day interval in the backend's local time.
    """
    seven_days_ago = datetime.now() - timedelta(days=7)
    total = db.scalar(select(func.count(User.user_id))) or 0
    new_last_7_days = db.scalar(
        select(func.count(User.user_id)).where(User.created_at >= seven_days_ago)
    ) or 0
    suspended = db.scalar(
        select(func.count(User.user_id)).where(User.account_status == "SUSPENDED")
    ) or 0
    return AdminUsersSummary(
        total=total, new_last_7_days=new_last_7_days, suspended=suspended,
    )


@router.get("/dashboard", response_model=AdminDashboardOut)
def admin_dashboard(db: Session = Depends(get_db)):
    """Accurate admin-home statistics and recorded audit events.

    Read only, administrator-protected at router level. Counts use ALL database
    records, not a paginated list. No made-up flagged/review/last-seen values.
    An empty audit log produces an empty list, not synthetic activities.
    """
    users = registered_users_summary(db)
    active_accounts = db.scalar(
        select(func.count(User.user_id)).where(User.account_status == "ACTIVE")
    ) or 0
    food_records = db.scalar(text("SELECT COUNT(*) FROM foods")) or 0
    recipe_records = db.scalar(text("SELECT COUNT(*) FROM recipes")) or 0

    activities = db.execute(text("""
        SELECT action, entity_type, description, created_at
        FROM audit_logs
        ORDER BY created_at DESC, audit_log_id DESC
        LIMIT 5
    """)).mappings().all()

    return AdminDashboardOut(
        total_users=users.total,
        new_last_7_days=users.new_last_7_days,
        active_accounts=active_accounts,
        suspended_accounts=users.suspended,
        food_records=food_records,
        recipe_records=recipe_records,
        recent_activity=[AdminRecentActivityOut(**dict(row)) for row in activities],
    )


# -------------------- Admin System Activity (US#16) --------------------
# Reads ACTUAL database audit events. This does not infer historical events or
# fabricate failed logins / external API errors that have not been recorded.

class AdminSystemActivityOut(BaseModel):
    id: int
    actor_user_id: int | None = None
    action: str
    entity_type: str | None = None
    entity_id: int | None = None
    description: str | None = None
    created_at: datetime | None = None


class AdminSystemActivityPage(BaseModel):
    items: list[AdminSystemActivityOut]
    total: int
    limit: int
    offset: int


def _audit_change(
    db: Session, admin: User, action: str, entity_type: str,
    entity_id: int, description: str,
) -> None:
    """Write the audit event in the SAME transaction as the change.

    A failure to write the event rolls back the associated data modification.
    No passwords, tokens, dates of birth or nutritional measurements are logged.
    """
    db.execute(text("""
        INSERT INTO audit_logs (user_id, action, entity_type, entity_id, description)
        VALUES (:actor, :action, :type, :entity, :description)
    """), {
        'actor': admin.user_id, 'action': action, 'type': entity_type,
        'entity': entity_id, 'description': description,
    })


@router.get('/system-activity', response_model=AdminSystemActivityPage)
def admin_system_activity(
    q: str | None = Query(default=None, max_length=100),
    limit: int = Query(default=30, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    db: Session = Depends(get_db),
):
    """View recorded audit events, newest first, with search and pagination.

    The audit_logs table is part of the existing schema. The list may be empty
    until a write operation produces an audit event after this update.
    """
    filters: list[str] = []
    params: dict[str, object] = {'limit': limit, 'offset': offset}
    if q and q.strip():
        filters.append("""(LOWER(action) LIKE :query OR LOWER(COALESCE(entity_type, '')) LIKE :query OR LOWER(COALESCE(description, '')) LIKE :query)""")
        params['query'] = f'%{q.strip().lower()}%'
    where = (' WHERE ' + ' AND '.join(filters)) if filters else ''
    total = db.scalar(text('SELECT COUNT(*) FROM audit_logs' + where), params) or 0
    rows = db.execute(text("""
        SELECT audit_log_id AS id, user_id AS actor_user_id,
               action, entity_type, entity_id, description, created_at
        FROM audit_logs
    """ + where + " ORDER BY created_at DESC, audit_log_id DESC LIMIT :limit OFFSET :offset"),
        params).mappings().all()
    return AdminSystemActivityPage(
        items=[AdminSystemActivityOut(**dict(row)) for row in rows],
        total=total, limit=limit, offset=offset,
    )


@router.get("/users/{user_id}", response_model=AdminUserOut)
def get_user(user_id: int, db: Session = Depends(get_db)):
    return _to_user_out(_lookup_user(db, user_id))


@router.post("/users", response_model=AdminUserOut, status_code=status.HTTP_201_CREATED)
def create_user(
    body: AdminCreateUserIn, db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    """UA-03: create a user with hashed password and database-defined role."""
    email = str(body.email).strip().lower()
    name = body.full_name.strip()
    if not name:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, "Full name cannot be blank")
    # Existing security.py uses bcrypt, which silently truncates at 72 bytes.
    if len(body.password.encode("utf-8")) > 72:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, "Password must be at most 72 UTF-8 bytes")
    _lookup_role(db, body.role_id)
    if db.scalar(select(User.user_id).where(User.email == email)) is not None:
        raise HTTPException(status.HTTP_409_CONFLICT, "An account with this email already exists")

    user = User(email=email, password_hash=hash_password(body.password), role_id=body.role_id)
    user.details = UserDetails(display_name=name)
    db.add(user)
    try:
        db.flush()  # Assign the new ID before the audit row is written.
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(status.HTTP_409_CONFLICT, 'Could not create account due to conflicting data') from exc
    _audit_change(db, admin, 'ADMIN_USER_CREATED', 'user', user.user_id,
                  f'User account #{user.user_id} created')
    _commit(db)
    db.refresh(user)
    return _to_user_out(user)


@router.patch("/users/{user_id}", response_model=AdminUserOut)
def update_user(
    user_id: int,
    body: AdminUpdateUserIn,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    """UA-05: update name, email and role (phone requires DB migration)."""
    user = _lookup_user(db, user_id)
    fields = body.model_fields_set
    if not fields:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, "Provide at least one field")

    if "email" in fields:
        if body.email is None:
            raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, "Email cannot be empty")
        email = str(body.email).strip().lower()
        other_id = db.scalar(select(User.user_id).where(User.email == email))
        if other_id is not None and other_id != user_id:
            raise HTTPException(status.HTTP_409_CONFLICT, "An account with this email already exists")
        user.email = email

    if "full_name" in fields:
        if body.full_name is None or not body.full_name.strip():
            raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, "Full name cannot be blank")
        if user.details is None:
            user.details = UserDetails(display_name=body.full_name.strip())
        else:
            user.details.display_name = body.full_name.strip()

    if "role_id" in fields:
        if body.role_id is None:
            raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, "Role cannot be empty")
        role = _lookup_role(db, body.role_id)
        if role.role_id != user.role_id:
            if user.user_id == admin.user_id:
                raise HTTPException(status.HTTP_403_FORBIDDEN, "Cannot change your own admin role")
            if user.role.access_type == "ADMIN" and role.access_type != "ADMIN":
                _ensure_not_last_admin(db, user)
            user.role_id = role.role_id
            user.role = role

    db.add(user)
    _audit_change(db, admin, 'ADMIN_USER_UPDATED', 'user', user.user_id,
                  f'User account #{user.user_id} updated')
    _commit(db)
    db.refresh(user)
    return _to_user_out(user)


@router.post("/users/{user_id}/suspend", response_model=AdminUserOut)
def suspend_user(
    user_id: int,
    body: AdminSuspendUserIn,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    """UA-06: account is blocked immediately, even with an existing JWT."""
    # Admin suspension reason is required by UA-06 even for direct API calls.
    if not body.reason.strip():
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, "A suspension reason is required")
    user = _lookup_user(db, user_id)
    if user.user_id == admin.user_id:
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Cannot suspend your own admin account")
    if user.account_status == "ACTIVE":
        _ensure_not_last_admin(db, user)
        user.account_status = "SUSPENDED"
        user.suspended_at = datetime.now()
    user.suspension_reason = body.reason.strip() or None
    db.add(user)
    _audit_change(db, admin, 'ADMIN_USER_SUSPENDED', 'user', user.user_id,
                  f'User account #{user.user_id} suspended')
    _commit(db)
    db.refresh(user)
    return _to_user_out(user)


@router.post("/users/{user_id}/reactivate", response_model=AdminUserOut)
def reactivate_user(
    user_id: int, db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    """UA-07: restore an account only if its assigned role is active."""
    user = _lookup_user(db, user_id)
    if user.role.status != "ACTIVE":
        raise HTTPException(status.HTTP_409_CONFLICT, "Cannot reactivate an account with a suspended role")
    user.account_status = "ACTIVE"
    user.suspension_reason = None
    user.suspended_at = None
    db.add(user)
    _audit_change(db, admin, 'ADMIN_USER_REACTIVATED', 'user', user.user_id,
                  f'User account #{user.user_id} reactivated')
    _commit(db)
    db.refresh(user)
    return _to_user_out(user)


@router.delete("/users/{user_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_user(
    user_id: int,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    """UA-08: permanently delete the account; dependant rows may be cascaded by MySQL."""
    user = _lookup_user(db, user_id)
    if user.user_id == admin.user_id:
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Cannot delete your own admin account")
    _ensure_not_last_admin(db, user)
    db.delete(user)
    _audit_change(db, admin, 'ADMIN_USER_DELETED', 'user', user_id,
                  f'User account #{user_id} deleted')
    _commit(db)
    return Response(status_code=status.HTTP_204_NO_CONTENT)

# Admin User Profiles: personal measurements stored in user_details.
# This is distinct from account/role management. Profiles are read-only here;
# profile create/edit/suspend actions will be implemented separately.
class AdminProfileOut(BaseModel):
    user_id: int
    full_name: str
    email: str
    date_of_birth: date | None = None
    age: int | None = None
    height_cm: float | None = None
    weight_kg: float | None = None
    bmi: float | None = None
    account_status: str


class AdminProfilesPage(BaseModel):
    items: list[AdminProfileOut]
    total: int
    limit: int
    offset: int


def _profile_out(user: User) -> AdminProfileOut:
    details = user.details
    height = float(details.height_cm) if details and details.height_cm is not None else None
    weight = float(details.weight_kg) if details and details.weight_kg is not None else None
    dob = details.date_of_birth if details else None
    today = date.today()
    age = (
        today.year - dob.year - ((today.month, today.day) < (dob.month, dob.day))
        if dob is not None else None
    )
    bmi = round(weight / ((height / 100) ** 2), 1) if height and height > 0 and weight and weight > 0 else None
    return AdminProfileOut(
        user_id=user.user_id,
        full_name=(details.display_name or '').strip() if details else '',
        email=user.email,
        date_of_birth=dob,
        age=age,
        height_cm=height,
        weight_kg=weight,
        bmi=bmi,
        account_status=user.account_status,
    )


@router.get('/profiles', response_model=AdminProfilesPage)
def list_user_profiles(
    q: str | None = Query(default=None, max_length=100),
    limit: int = Query(default=50, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    db: Session = Depends(get_db),
):
    """Read real personal profiles; admin-protected by the router."""
    filters = [Role.access_type == 'USER']
    if q and q.strip():
        term = f"%{q.strip().lower()}%"
        filters.append(or_(func.lower(User.email).like(term), func.lower(UserDetails.display_name).like(term)))
    base = (
        select(User)
        .join(UserDetails, User.user_id == UserDetails.user_id)
        .join(Role, User.role_id == Role.role_id)
        .where(*filters)
    )
    total = db.scalar(
        select(func.count(User.user_id))
        .join(UserDetails, User.user_id == UserDetails.user_id)
        .join(Role, User.role_id == Role.role_id)
        .where(*filters)
    ) or 0
    users = db.scalars(
        base.options(selectinload(User.details))
        .order_by(User.user_id.desc())
        .offset(offset).limit(limit)
    ).all()
    return AdminProfilesPage(items=[_profile_out(user) for user in users], total=total, limit=limit, offset=offset)




class AdminEligibleProfileAccount(BaseModel):
    user_id: int
    full_name: str
    email: str


def _profile_is_initialized(details: UserDetails | None) -> bool:
    """An account's name alone is not a completed nutrition/personal profile.

    Creating an account auto-inserts user_details(display_name); treat it as
    profile-eligible until at least one personal data field has been completed.
    """
    if details is None:
        return False
    return any(value is not None for value in (
        details.date_of_birth, details.height_cm, details.weight_kg,
        details.gender, details.activity_level,
    ))


@router.get('/profiles/eligible-accounts', response_model=list[AdminEligibleProfileAccount])
def list_eligible_profile_accounts(
    q: str | None = Query(default=None, max_length=100),
    limit: int = Query(default=100, ge=1, le=100),
    db: Session = Depends(get_db),
):
    """Existing ACTIVE standard users without initialized personal profiles.

    Admin accounts and users whose DOB/anthropometrics are already set cannot
    be selected here. Avoids accidentally duplicating or overwriting profiles.
    """
    filters = [
        Role.access_type == 'USER',
        User.account_status == 'ACTIVE',
        UserDetails.date_of_birth.is_(None),
        UserDetails.height_cm.is_(None),
        UserDetails.weight_kg.is_(None),
        UserDetails.gender.is_(None),
        UserDetails.activity_level.is_(None),
    ]
    if q and q.strip():
        term = f'%{q.strip().lower()}%'
        filters.append(or_(func.lower(User.email).like(term), func.lower(UserDetails.display_name).like(term)))
    users = db.scalars(
        select(User)
        .join(Role, User.role_id == Role.role_id)
        .outerjoin(UserDetails, User.user_id == UserDetails.user_id)
        .where(*filters)
        .options(selectinload(User.details))
        .order_by(User.user_id.desc())
        .limit(limit)
    ).all()
    return [AdminEligibleProfileAccount(
        user_id=user.user_id,
        email=user.email,
        full_name=(user.details.display_name or '').strip() if user.details else '',
    ) for user in users]


@router.get('/profiles/{user_id}', response_model=AdminProfileOut)
def get_user_profile(user_id: int, db: Session = Depends(get_db)):
    """Read a specific user's personal details, without exposing account secrets."""
    user = db.scalar(
        select(User)
        .join(UserDetails, User.user_id == UserDetails.user_id)
        .join(Role, User.role_id == Role.role_id)
        .options(selectinload(User.details))
        .where(User.user_id == user_id, Role.access_type == 'USER')
    )
    if user is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, 'User profile not found')
    return _profile_out(user)



class AdminCreateProfileIn(BaseModel):
    """Personal profile is bound to an existing USER account.

    The numeric DB columns have two decimal places; BMI is computed on read,
    never stored as a duplicated/derived column.
    """
    user_id: int = Field(gt=0)
    full_name: str = Field(min_length=1, max_length=100)
    date_of_birth: date
    height_cm: Decimal = Field(ge=Decimal('30'), le=Decimal('300'), decimal_places=2)
    weight_kg: Decimal = Field(ge=Decimal('1'), le=Decimal('999'), decimal_places=2)


@router.post('/profiles', response_model=AdminProfileOut, status_code=status.HTTP_201_CREATED)
def create_user_profile(
    body: AdminCreateProfileIn, db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    """Initialize personal details of an existing account; never create a USER here."""
    name = body.full_name.strip()
    if not name:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, 'Full name cannot be blank')
    if body.date_of_birth > date.today() or body.date_of_birth < date(1900, 1, 1):
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, 'Choose a valid past date of birth')

    # Locks user row for the transaction to avoid two simultaneous creations.
    user = _lookup_user(db, body.user_id)
    if user.role.access_type != 'USER':
        raise HTTPException(status.HTTP_403_FORBIDDEN, 'A personal profile requires a standard user account')
    if user.account_status != 'ACTIVE':
        raise HTTPException(status.HTTP_409_CONFLICT, 'Activate this account before creating its profile')
    if _profile_is_initialized(user.details):
        raise HTTPException(status.HTTP_409_CONFLICT,
                            'This user already has personal profile data. Use Edit Profile instead')

    if user.details is None:
        user.details = UserDetails()
    user.details.display_name = name
    user.details.date_of_birth = body.date_of_birth
    user.details.height_cm = body.height_cm
    user.details.weight_kg = body.weight_kg
    db.add(user)
    _audit_change(db, admin, 'ADMIN_PROFILE_CREATED', 'user_profile', user.user_id,
                  f'Profile for user #{user.user_id} created')
    _commit(db)
    db.refresh(user)
    return _profile_out(user)


class AdminUpdateProfileIn(BaseModel):
    """Update an existing ordinary user's personal details, not their login.

    Use PATCH semantics: omitted fields remain unchanged. Explicit nulls are
    rejected so an accidental empty input cannot erase existing measurements.
    """
    full_name: str | None = Field(default=None, min_length=1, max_length=100)
    date_of_birth: date | None = None
    height_cm: Decimal | None = Field(default=None, ge=Decimal('30'), le=Decimal('300'), decimal_places=2)
    weight_kg: Decimal | None = Field(default=None, ge=Decimal('1'), le=Decimal('999'), decimal_places=2)


@router.patch('/profiles/{user_id}', response_model=AdminProfileOut)
def update_user_profile(
    user_id: int,
    body: AdminUpdateProfileIn,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    """US#5: admin edits an existing USER's profile and sees fresh BMI/age."""
    fields = body.model_fields_set
    if not fields:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, 'Provide at least one field to update')
    if any(getattr(body, name) is None for name in fields):
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, 'Profile fields cannot be null')

    user = _lookup_user(db, user_id)
    if user.role.access_type != 'USER' or user.details is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, 'User profile not found')
    if 'full_name' in fields:
        name = body.full_name.strip()
        if not name:
            raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, 'Full name cannot be blank')
        user.details.display_name = name
    if 'date_of_birth' in fields:
        if body.date_of_birth > date.today() or body.date_of_birth < date(1900, 1, 1):
            raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, 'Choose a valid past date of birth')
        user.details.date_of_birth = body.date_of_birth
    if 'height_cm' in fields:
        user.details.height_cm = body.height_cm
    if 'weight_kg' in fields:
        user.details.weight_kg = body.weight_kg

    _audit_change(db, admin, 'ADMIN_PROFILE_UPDATED', 'user_profile', user.user_id,
                  f'Profile for user #{user.user_id} updated')
    _commit(db)
    db.refresh(user)
    return _profile_out(user)


# -------------------- Admin Food Records (US#13) --------------------
# Foods have API/MANUAL/ADMIN source values but *no* verification/flag status
# column in the existing schema. Never generate fictional review statuses.


class AdminFoodRecordOut(BaseModel):
    id: int
    name: str
    brand: str | None = None
    source: str
    default_serving_size: Decimal
    serving_unit: str
    calories_kcal: Decimal
    protein_g: Decimal
    fat_g: Decimal | None = None
    omega3_g: Decimal | None = None
    omega6_g: Decimal | None = None


class AdminFoodRecordsPage(BaseModel):
    items: list[AdminFoodRecordOut]
    total: int
    limit: int
    offset: int


class AdminUpdateFoodIn(BaseModel):
    # The backend's original foods table has no flag or verification column.
    name: str | None = Field(default=None, min_length=1, max_length=255)
    calories_kcal: Decimal | None = Field(
        default=None, ge=0, max_digits=10, decimal_places=2)
    protein_g: Decimal | None = Field(
        default=None, ge=0, max_digits=10, decimal_places=3)
    fat_g: Decimal | None = Field(
        default=None, ge=0, max_digits=10, decimal_places=3)
    omega3_g: Decimal | None = Field(
        default=None, ge=0, max_digits=10, decimal_places=3)
    omega6_g: Decimal | None = Field(
        default=None, ge=0, max_digits=10, decimal_places=3)


def _food_out(food: Food) -> AdminFoodRecordOut:
    return AdminFoodRecordOut(
        id=food.food_id,
        name=food.name,
        brand=food.brand,
        source=food.source,
        default_serving_size=food.default_serving_size,
        serving_unit=food.serving_unit,
        calories_kcal=food.calories_kcal,
        protein_g=food.protein_g,
        fat_g=food.fat_g,
        omega3_g=food.omega3_g,
        omega6_g=food.omega6_g,
    )


def _get_food_for_admin(db: Session, food_id: int) -> Food:
    food = db.get(Food, food_id)
    if food is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, 'Food record not found')
    return food


@router.get('/food-records', response_model=AdminFoodRecordsPage)
def admin_list_food_records(
    q: str | None = Query(default=None, max_length=100),
    limit: int = Query(default=50, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    db: Session = Depends(get_db),
):
    """Search actual stored foods and return an accurate total count."""
    filters = []
    if q and q.strip():
        term = f"%{q.strip().lower()}%"
        filters.append(or_(
            func.lower(Food.name).like(term),
            func.lower(func.coalesce(Food.brand, '')).like(term),
            func.lower(Food.source).like(term),
        ))
    base = select(Food)
    if filters:
        base = base.where(*filters)
    total = db.scalar(
        select(func.count(Food.food_id)).where(*filters)
    ) or 0
    foods = db.scalars(
        base.order_by(Food.food_id.desc()).offset(offset).limit(limit)
    ).all()
    return AdminFoodRecordsPage(
        items=[_food_out(food) for food in foods],
        total=total, limit=limit, offset=offset,
    )


@router.get('/food-records/{food_id}', response_model=AdminFoodRecordOut)
def admin_get_food_record(food_id: int, db: Session = Depends(get_db)):
    return _food_out(_get_food_for_admin(db, food_id))


@router.patch('/food-records/{food_id}', response_model=AdminFoodRecordOut)
def admin_update_food_record(
    food_id: int, body: AdminUpdateFoodIn,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    """Correct a food's values for *future* log snapshots.

    Historical food_logs have their own saved nutrient values; they are not
    retroactively changed by an edit to a food catalog entry.
    """
    fields = body.model_fields_set
    if not fields:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY,
                            'Provide at least one food field to update')
    food = _get_food_for_admin(db, food_id)
    for field in fields:
        value = getattr(body, field)
        if field in {'name', 'calories_kcal', 'protein_g'} and value is None:
            raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY,
                                f'{field} cannot be null')
        if field == 'name':
            value = value.strip()
            if not value:
                raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY,
                                    'Food name cannot be blank')
        setattr(food, field, value)
    _audit_change(db, admin, 'ADMIN_FOOD_UPDATED', 'food', food_id,
                  f'Food record #{food_id} updated')
    _commit(db)
    db.refresh(food)
    return _food_out(food)


@router.delete('/food-records/{food_id}', status_code=status.HTTP_204_NO_CONTENT)
def admin_delete_food_record(
    food_id: int, db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    """Delete only unused foods; preserve existing logs and recipe ingredients.

    food_logs use ON DELETE SET NULL in MySQL, but removing their catalog food
    could make historical entries harder to interpret. Reject if any logs exist.
    recipe_ingredients use ON DELETE RESTRICT; detect those too for clear errors.
    """
    food = _get_food_for_admin(db, food_id)
    log_count = db.scalar(
        select(func.count(FoodLog.food_log_id)).where(FoodLog.food_id == food_id)
    ) or 0
    if log_count:
        raise HTTPException(status.HTTP_409_CONFLICT,
                            'This food is used in saved food logs and cannot be deleted.')
    recipe_count = db.scalar(text(
        'SELECT COUNT(*) FROM recipe_ingredients WHERE food_id = :food_id'
    ), {'food_id': food_id}) or 0
    if recipe_count:
        raise HTTPException(status.HTTP_409_CONFLICT,
                            'This food is used by recipes and cannot be deleted.')
    db.delete(food)
    _audit_change(db, admin, 'ADMIN_FOOD_DELETED', 'food', food_id,
                  f'Food record #{food_id} deleted')
    _commit(db)  # Also converts foreign-key races to HTTP 409.
    return Response(status_code=status.HTTP_204_NO_CONTENT)


# ---------------------------------------------------------------------------
# US#14 - Recipe catalogue management (separate from /recipes, which is
# restricted to a user's own authored recipes).
#
# Important: "allergen_review_status" is not a Flagged/Approved moderation
# queue. Neither this list nor the edit form asserts a recipe is allergen-safe.
# Ingredients are linked foods. Metadata editing below intentionally does NOT
# edit those links or directly overwrite stored/calculated nutrient totals.
# ---------------------------------------------------------------------------

class AdminRecipeIngredientOut(BaseModel):
    food_id: int
    food_name: str
    quantity: float
    unit: str


class AdminRecipeRecordOut(BaseModel):
    id: int
    name: str
    description: str | None = None
    instructions: str | None = None
    servings: int
    source: str
    submitted_by: str | None = None
    submitter_email: str | None = None
    allergen_review_status: str
    calories_kcal: float
    protein_g: float
    omega3_g: float | None = None
    omega6_g: float | None = None
    created_at: datetime | None = None
    updated_at: datetime | None = None
    ingredients: list[AdminRecipeIngredientOut]


class AdminRecipeRecordsPage(BaseModel):
    items: list[AdminRecipeRecordOut]
    total: int
    limit: int
    offset: int


class AdminUpdateRecipeIn(BaseModel):
    # Ingredient links are not plain text: a future dedicated ingredient editor
    # must validate linked foods, serving units and recalculate ALL nutrients.
    name: str | None = Field(default=None, min_length=1, max_length=255)
    description: str | None = Field(default=None, max_length=5000)
    instructions: str | None = Field(default=None, max_length=16000)
    servings: int | None = Field(default=None, ge=1, le=100)

    model_config = {"extra": "forbid"}


def _recipe_query():
    return """
      SELECT r.recipe_id AS id, r.name, r.description, r.instructions,
             r.servings, r.source, r.allergen_review_status,
             r.calories_kcal, r.protein_g, r.omega3_g, r.omega6_g,
             r.created_at, r.updated_at,
             CASE WHEN r.user_id IS NULL THEN NULL
               ELSE COALESCE(NULLIF(ud.display_name, ''), u.email) END AS submitted_by,
             u.email AS submitter_email
        FROM recipes r
        LEFT JOIN users u ON u.user_id = r.user_id
        LEFT JOIN user_details ud ON ud.user_id = r.user_id
    """


def _admin_recipe_ingredients(db: Session, recipe_ids: list[int]) -> dict[int, list[AdminRecipeIngredientOut]]:
    if not recipe_ids:
        return {}
    args = {f'rid_{i}': rid for i, rid in enumerate(recipe_ids)}
    slots = ', '.join(':' + name for name in args)
    rows = db.execute(text(f"""
        SELECT ri.recipe_id, ri.food_id, f.name AS food_name, ri.quantity, ri.unit
          FROM recipe_ingredients ri
          JOIN foods f ON f.food_id = ri.food_id
         WHERE ri.recipe_id IN ({slots})
         ORDER BY ri.recipe_id, ri.recipe_ingredient_id
    """), args).mappings().all()
    result: dict[int, list[AdminRecipeIngredientOut]] = {}
    for row in rows:
        result.setdefault(int(row['recipe_id']), []).append(
            AdminRecipeIngredientOut(
                food_id=int(row['food_id']), food_name=row['food_name'],
                quantity=float(row['quantity']), unit=row['unit'],
            )
        )
    return result


def _recipe_outputs(db: Session, rows) -> list[AdminRecipeRecordOut]:
    ingredients = _admin_recipe_ingredients(db, [int(row['id']) for row in rows])
    return [AdminRecipeRecordOut(
        **dict(row), ingredients=ingredients.get(int(row['id']), [])
    ) for row in rows]


@router.get('/recipe-records', response_model=AdminRecipeRecordsPage)
def admin_list_recipe_records(
    q: str | None = Query(default=None, max_length=100),
    limit: int = Query(default=50, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    db: Session = Depends(get_db),
):
    """Admin-only, searchable, paginated recipe catalogue (no invented flags)."""
    where = ''
    args: dict = {'limit': limit, 'offset': offset}
    if q and q.strip():
        where = """ WHERE (
            LOWER(r.name) LIKE :term OR LOWER(COALESCE(r.description, '')) LIKE :term
            OR LOWER(r.source) LIKE :term OR LOWER(COALESCE(u.email, '')) LIKE :term
            OR LOWER(COALESCE(ud.display_name, '')) LIKE :term
        )"""
        args['term'] = f'%{q.strip().lower()}%'

    count_query = """
        SELECT COUNT(*) FROM recipes r
        LEFT JOIN users u ON u.user_id = r.user_id
        LEFT JOIN user_details ud ON ud.user_id = r.user_id
    """ + where
    total = db.scalar(text(count_query), args) or 0
    query = _recipe_query() + where + ' ORDER BY r.recipe_id DESC LIMIT :limit OFFSET :offset'
    rows = db.execute(text(query), args).mappings().all()
    return AdminRecipeRecordsPage(
        items=_recipe_outputs(db, rows), total=int(total),
        limit=limit, offset=offset,
    )


def _admin_get_recipe(db: Session, recipe_id: int) -> AdminRecipeRecordOut:
    if recipe_id < 1:
        raise HTTPException(422, 'Recipe ID must be positive')
    row = db.execute(text(
        _recipe_query() + ' WHERE r.recipe_id = :rid'
    ), {'rid': recipe_id}).mappings().first()
    if row is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, 'Recipe record not found')
    return _recipe_outputs(db, [row])[0]


@router.get('/recipe-records/{recipe_id}', response_model=AdminRecipeRecordOut)
def admin_get_recipe_record(recipe_id: int, db: Session = Depends(get_db)):
    return _admin_get_recipe(db, recipe_id)


@router.patch('/recipe-records/{recipe_id}', response_model=AdminRecipeRecordOut)
def admin_update_recipe_record(
    recipe_id: int, body: AdminUpdateRecipeIn,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    """Metadata corrections only. Keep linked foods and nutrient totals intact."""
    _admin_get_recipe(db, recipe_id)
    fields = body.model_fields_set
    if not fields:
        raise HTTPException(422, 'Provide at least one recipe field')
    values = {'rid': recipe_id}
    setters = []
    for field in sorted(fields):
        value = getattr(body, field)
        if value is None:
            raise HTTPException(422, f'{field} cannot be null')
        if isinstance(value, str):
            value = value.strip()
            if field == 'name' and not value:
                raise HTTPException(422, 'Recipe name cannot be blank')
        values[field] = value
        setters.append(f'{field} = :{field}')
    try:
        db.execute(text(
            'UPDATE recipes SET ' + ', '.join(setters)
            + ' WHERE recipe_id = :rid'
        ), values)
        _audit_change(db, admin, 'ADMIN_RECIPE_UPDATED', 'recipe', recipe_id,
                      f'Recipe record #{recipe_id} updated')
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(409, 'Could not update this recipe record') from exc
    except Exception:
        db.rollback()
        raise
    return _admin_get_recipe(db, recipe_id)


@router.delete('/recipe-records/{recipe_id}', status_code=status.HTTP_204_NO_CONTENT)
def admin_delete_recipe_record(
    recipe_id: int, db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    """Hard delete with DB-defined cascades for ingredients, diets, allergens,
    and users' saved favourites. UI must ask for explicit confirmation.
    """
    _admin_get_recipe(db, recipe_id)
    try:
        db.execute(text('DELETE FROM recipes WHERE recipe_id = :rid'), {'rid': recipe_id})
        _audit_change(db, admin, 'ADMIN_RECIPE_DELETED', 'recipe', recipe_id,
                      f'Recipe record #{recipe_id} deleted')
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(409, 'This recipe is referenced by records that prevent deletion') from exc
    except Exception:
        db.rollback()
        raise
    return Response(status_code=status.HTTP_204_NO_CONTENT)


# ---------------------------------------------------------------------------
# US#18: core nutrients are fixed; optional custom definitions come from
# the additive nutrient_definitions table. Custom definitions are NOT yet used
# for food-log calculations, goals, or reports (Phase 2B).
# ---------------------------------------------------------------------------

class AdminNutrientOut(BaseModel):
    id: str
    name: str
    unit: str
    required: bool
    scope: str
    configurable: bool = False
    active: bool = True


@router.get('/nutrients', response_model=list[AdminNutrientOut])
def admin_list_nutrients(db: Session = Depends(get_db)):
    """Fixed nutrient capabilities plus MySQL-backed custom definitions.

    Only the original fixed fields participate in food logging and reports.
    The custom definitions returned here are metadata only until Phase 2B.
    """
    builtin = [
        AdminNutrientOut(id='calories', name='Calories', unit='kcal',
                         required=True, scope='Food logs and goals'),
        AdminNutrientOut(id='protein', name='Protein', unit='g',
                         required=True, scope='Food logs and goals'),
        AdminNutrientOut(id='omega3', name='Omega-3', unit='g',
                         required=False, scope='Food logs and goals'),
        AdminNutrientOut(id='omega6', name='Omega-6', unit='g',
                         required=False, scope='Food logs and goals'),
        AdminNutrientOut(id='water', name='Water', unit='ml',
                         required=True, scope='Water logs and goals'),
        AdminNutrientOut(id='fat', name='Fat', unit='g',
                         required=False, scope='Food catalogue only'),
        AdminNutrientOut(id='carbohydrates', name='Carbohydrates', unit='g',
                         required=False, scope='Food catalogue only'),
        AdminNutrientOut(id='fibre', name='Fibre', unit='g',
                         required=False, scope='Food catalogue only'),
    ]
    custom = db.scalars(select(NutrientDefinition).order_by(NutrientDefinition.nutrient_id)).all()
    return builtin + [
        AdminNutrientOut(
            id=f'custom:{n.nutrient_id}', name=n.name, unit=n.unit,
            required=False, scope='Custom definition — not tracked yet',
            configurable=True, active=n.is_active,
        ) for n in custom
    ]
