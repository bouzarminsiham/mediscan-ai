from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.core.db import get_db
from app.core.encryption import (
    ProfileDataIntegrityError,
    ProfileEncryptionUnavailable,
    decrypt_profile_name,
    encrypt_profile_name,
)
from app.core.security import create_token, current_user_id, read_token

from . import service
from .models import User
from .schemas import (
    AccessTokenResponse,
    LoginRequest,
    ProfileUpdate,
    RefreshRequest,
    RegisterRequest,
    TokenResponse,
    UserResponse,
)

router = APIRouter(tags=["auth"])


def _profile_response(user: User) -> UserResponse:
    try:
        full_name = decrypt_profile_name(user.full_name_encrypted)
    except ProfileEncryptionUnavailable as exc:
        raise HTTPException(503, "Profile encryption is unavailable") from exc
    except ProfileDataIntegrityError as exc:
        raise HTTPException(500, "Stored profile name cannot be decrypted") from exc
    return UserResponse(id=user.id, email=user.email, full_name=full_name)


@router.post("/auth/register", response_model=UserResponse, status_code=201)
def register(data: RegisterRequest, db: Session = Depends(get_db)):
    user = service.create_user(db, data.email, data.password)
    if user is None:
        raise HTTPException(409, "Email already registered")
    return _profile_response(user)


@router.post("/auth/login", response_model=TokenResponse)
def login(data: LoginRequest, db: Session = Depends(get_db)):
    user = service.authenticate(db, data.email, data.password)
    if user is None:
        raise HTTPException(401, "Invalid credentials")
    return TokenResponse(
        access_token=create_token(user.id, "access"),
        refresh_token=create_token(user.id, "refresh"),
    )


@router.post("/auth/refresh", response_model=AccessTokenResponse)
def refresh(data: RefreshRequest, db: Session = Depends(get_db)):
    user_id = read_token(data.refresh_token, "refresh")
    if db.get(User, user_id) is None:
        raise HTTPException(401, "Invalid or expired token")
    return AccessTokenResponse(access_token=create_token(user_id, "access"))


@router.get("/users/me", response_model=UserResponse)
def read_me(user_id: str = Depends(current_user_id), db: Session = Depends(get_db)):
    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(401, "Invalid or expired token")
    return _profile_response(user)


@router.put("/users/me", response_model=UserResponse)
def update_me(
    data: ProfileUpdate,
    user_id: str = Depends(current_user_id),
    db: Session = Depends(get_db),
):
    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(401, "Invalid or expired token")
    try:
        encrypted_name = encrypt_profile_name(data.full_name)
    except ProfileEncryptionUnavailable as exc:
        raise HTTPException(503, "Profile encryption is unavailable") from exc
    return _profile_response(service.update_profile(db, user, encrypted_name))
