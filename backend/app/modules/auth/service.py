from datetime import datetime, timedelta, timezone
from hashlib import sha256

from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.security import hash_password, verify_password

from .models import RefreshToken, User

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


def store_refresh_token(db: Session, user_id: str, token: str) -> None:
    refresh_token = RefreshToken(
        token_hash=_token_hash(token),
        user_id=user_id,
        expires_at=datetime.now(timezone.utc)
        + timedelta(days=settings.jwt_refresh_days),
    )
    db.add(refresh_token)
    db.commit()


def is_refresh_token_active(db: Session, user_id: str, token: str) -> bool:
    return (
        db.scalar(
            select(RefreshToken.token_hash).where(
                RefreshToken.token_hash == _token_hash(token),
                RefreshToken.user_id == user_id,
                RefreshToken.revoked_at.is_(None),
                RefreshToken.expires_at > datetime.now(timezone.utc),
            )
        )
        is not None
    )


def revoke_refresh_token(db: Session, user_id: str, token: str) -> bool:
    refresh_token = db.get(RefreshToken, _token_hash(token))
    if refresh_token is None or refresh_token.user_id != user_id:
        return False
    if refresh_token.revoked_at is None:
        refresh_token.revoked_at = datetime.now(timezone.utc)
        db.commit()
    return True


def _token_hash(token: str) -> str:
    return sha256(token.encode("utf-8")).hexdigest()
