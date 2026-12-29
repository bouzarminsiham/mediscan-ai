from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.security import hash_password, verify_password

from .models import User

# Verified when the email is unknown, so both failures take a similar time.
_DUMMY_HASH = hash_password("dummy-password-1")


def create_user(db: Session, email: str, password: str) -> User | None:
    """Return None if the email is already used."""
    user = User(email=email.lower(), password_hash=hash_password(password))
    db.add(user)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        return None
    return user


def authenticate(db: Session, email: str, password: str) -> User | None:
    user = db.scalar(select(User).where(User.email == email.lower()))
    valid = verify_password(password, user.password_hash if user else _DUMMY_HASH)
    return user if user and valid else None


def update_profile(db: Session, user: User, full_name_encrypted: str | None) -> User:
    user.full_name_encrypted = full_name_encrypted
    db.commit()
    db.refresh(user)
    return user
