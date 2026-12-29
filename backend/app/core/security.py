from datetime import datetime, timedelta, timezone
from uuid import uuid4

import jwt
from argon2 import PasswordHasher
from argon2.exceptions import VerificationError
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from .config import settings

_hasher = PasswordHasher()
_bearer = HTTPBearer(auto_error=False)


def hash_password(password: str) -> str:
    return _hasher.hash(password)


def verify_password(password: str, password_hash: str) -> bool:
    try:
        return _hasher.verify(password_hash, password)
    except VerificationError:
        return False


def create_token(user_id: str, kind: str) -> str:
    """kind: "access" or "refresh"."""
    lifetime = (
        timedelta(minutes=settings.jwt_access_minutes)
        if kind == "access"
        else timedelta(days=settings.jwt_refresh_days)
    )
    payload = {
        "sub": user_id,
        "type": kind,
        "exp": datetime.now(timezone.utc) + lifetime,
        "jti": str(uuid4()),
    }
    return jwt.encode(payload, settings.jwt_secret, algorithm="HS256")


def read_token(token: str, kind: str) -> str:
    """Return the user id, or raise 401."""
    try:
        payload = jwt.decode(
            token,
            settings.jwt_secret,
            algorithms=["HS256"],
            options={"require": ["sub", "exp", "type"]},
        )
    except jwt.InvalidTokenError:
        payload = None
    if payload is None or payload["type"] != kind:
        raise HTTPException(401, "Invalid or expired token")
    return payload["sub"]


def current_user_id(
    credentials: HTTPAuthorizationCredentials | None = Depends(_bearer),
) -> str:
    """Dependency that every module uses to protect its routes."""
    if credentials is None:
        raise HTTPException(401, "Not authenticated")
    return read_token(credentials.credentials, "access")
