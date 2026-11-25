"""Create the first admin account (run once after the SQL scripts).

    python create_admin.py admin@nutriwise.app
"""
import getpass
import sys

from sqlalchemy import select

from app.database import SessionLocal
from app.models import Role, User, UserDetails
from app.security import hash_password


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit("Usage: python create_admin.py <email>")
    email = sys.argv[1].strip().lower()
    password = getpass.getpass("Password (min 8 characters): ")
    if len(password) < 8:
        sys.exit("Password must be at least 8 characters.")

    with SessionLocal() as db:
        if db.scalar(select(User).where(User.email == email)):
            sys.exit("A user with that email already exists.")
        role = db.scalar(select(Role).where(Role.name == "ADMIN"))
        if role is None:
            sys.exit("Role 'ADMIN' not found. Run nutriwise_roles.sql first.")
        user = User(email=email, password_hash=hash_password(password), role_id=role.role_id)
        user.details = UserDetails(display_name="Administrator")
        db.add(user)
        db.commit()
        print(f"Admin created: {email}")


if __name__ == "__main__":
    main()
