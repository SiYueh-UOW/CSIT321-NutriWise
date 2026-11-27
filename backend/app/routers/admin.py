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
from ..models import Role, User, UserDetails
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


@router.get("/users/{user_id}", response_model=AdminUserOut)
def get_user(user_id: int, db: Session = Depends(get_db)):
    return _to_user_out(_lookup_user(db, user_id))


@router.post("/users", response_model=AdminUserOut, status_code=status.HTTP_201_CREATED)
def create_user(body: AdminCreateUserIn, db: Session = Depends(get_db)):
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
    _commit(db)
    db.refresh(user)
    return _to_user_out(user)


@router.post("/users/{user_id}/reactivate", response_model=AdminUserOut)
def reactivate_user(user_id: int, db: Session = Depends(get_db)):
    """UA-07: restore an account only if its assigned role is active."""
    user = _lookup_user(db, user_id)
    if user.role.status != "ACTIVE":
        raise HTTPException(status.HTTP_409_CONFLICT, "Cannot reactivate an account with a suspended role")
    user.account_status = "ACTIVE"
    user.suspension_reason = None
    user.suspended_at = None
    db.add(user)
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
def create_user_profile(body: AdminCreateProfileIn, db: Session = Depends(get_db)):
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

    _commit(db)
    db.refresh(user)
    return _profile_out(user)
