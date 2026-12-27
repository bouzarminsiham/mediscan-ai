from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.core.db import get_db
from app.core.security import create_token, current_user_id, read_token

from . import service
from .models import User
from .schemas import (
    AccessTokenResponse,
    LoginRequest,
    RefreshRequest,
    RegisterRequest,
    TokenResponse,
    UserResponse,
)

router = APIRouter(tags=["auth"])


@router.post("/auth/register", response_model=UserResponse, status_code=201)
def register(data: RegisterRequest, db: Session = Depends(get_db)):
    user = service.create_user(db, data.email, data.password)
    if user is None:
        raise HTTPException(409, "Email already registered")
    return UserResponse(id=user.id, email=user.email)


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
    return UserResponse(id=user.id, email=user.email)
