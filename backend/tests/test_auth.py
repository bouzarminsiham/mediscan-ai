import pytest
from cryptography.fernet import Fernet
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, delete, select
from sqlalchemy.orm import Session
from sqlalchemy.pool import StaticPool

from app.core.config import settings
from app.core.db import Base, get_db
from app.core.encryption import decrypt_profile_name
from app.core.rate_limit import auth_rate_limiter
from app.modules.auth.models import RefreshToken, User
from app.main import app

USER = {"email": "test@example.com", "password": "secret123"}


@pytest.fixture
def test_engine():
    engine = create_engine(
        "sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool
    )
    Base.metadata.create_all(engine)
    yield engine
    engine.dispose()


@pytest.fixture
def client(test_engine, monkeypatch):
    monkeypatch.setattr(settings, "profile_encryption_key", Fernet.generate_key().decode())
    auth_rate_limiter.reset()

    def override():
        with Session(test_engine) as session:
            yield session

    app.dependency_overrides[get_db] = override
    yield TestClient(app)
    app.dependency_overrides.clear()
    auth_rate_limiter.reset()


def login(client):
    client.post("/api/v1/auth/register", json=USER)
    return client.post("/api/v1/auth/login", json=USER).json()


def test_register(client):
    response = client.post("/api/v1/auth/register", json=USER)
    assert response.status_code == 201
    assert "password" not in response.text


def test_duplicate_email(client):
    client.post("/api/v1/auth/register", json=USER)
    again = {**USER, "email": "TEST@example.com"}
    assert client.post("/api/v1/auth/register", json=again).status_code == 409


def test_weak_password(client):
    weak = {**USER, "password": "abc"}
    assert client.post("/api/v1/auth/register", json=weak).status_code == 422


def test_bad_login_same_answer(client):
    client.post("/api/v1/auth/register", json=USER)
    wrong = client.post("/api/v1/auth/login", json={**USER, "password": "wrong999"})
    unknown = client.post("/api/v1/auth/login", json={**USER, "email": "no@example.com"})
    assert wrong.status_code == unknown.status_code == 401
    assert wrong.json() == unknown.json()


def test_login_rate_limit_returns_429_with_retry_after(client):
    for _ in range(10):
        response = client.post("/api/v1/auth/login", json=USER)
        assert response.status_code == 401

    limited = client.post("/api/v1/auth/login", json=USER)

    assert limited.status_code == 429
    assert 1 <= int(limited.headers["Retry-After"]) <= 60


def test_register_rate_limit_returns_429_with_retry_after(client):
    for attempt in range(5):
        response = client.post(
            "/api/v1/auth/register",
            json={**USER, "email": f"user-{attempt}@example.com"},
        )
        assert response.status_code == 201

    limited = client.post(
        "/api/v1/auth/register",
        json={**USER, "email": "last@example.com"},
    )

    assert limited.status_code == 429
    assert 1 <= int(limited.headers["Retry-After"]) <= 60 * 60


def test_me_and_refresh(client):
    tokens = login(client)
    headers = {"Authorization": f"Bearer {tokens['access_token']}"}
    assert client.get("/api/v1/users/me", headers=headers).json()["email"] == USER["email"]
    refreshed = client.post(
        "/api/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]}
    )
    assert refreshed.status_code == 200


def test_logout_revokes_refresh_token_but_not_access_token(client):
    tokens = login(client)
    headers = {"Authorization": f"Bearer {tokens['access_token']}"}

    logout_response = client.post(
        "/api/v1/auth/logout",
        json={"refresh_token": tokens["refresh_token"]},
    )

    assert logout_response.status_code == 204
    assert logout_response.content == b""
    assert (
        client.post(
            "/api/v1/auth/refresh",
            json={"refresh_token": tokens["refresh_token"]},
        ).status_code
        == 401
    )
    assert client.get("/api/v1/users/me", headers=headers).status_code == 200


def test_logout_is_idempotent_and_database_stores_only_token_hash(client, test_engine):
    tokens = login(client)
    payload = {"refresh_token": tokens["refresh_token"]}

    assert client.post("/api/v1/auth/logout", json=payload).status_code == 204
    assert client.post("/api/v1/auth/logout", json=payload).status_code == 204

    with Session(test_engine) as db:
        token_rows = db.scalars(select(RefreshToken)).all()
    assert len(token_rows) == 1
    assert token_rows[0].token_hash != tokens["refresh_token"]
    assert token_rows[0].revoked_at is not None


def test_logout_accepts_signed_refresh_token_without_active_record(client, test_engine):
    tokens = login(client)
    with Session(test_engine) as db:
        db.execute(delete(RefreshToken))
        db.commit()

    logout_response = client.post(
        "/api/v1/auth/logout",
        json={"refresh_token": tokens["refresh_token"]},
    )
    assert logout_response.status_code == 204
    assert (
        client.post(
            "/api/v1/auth/refresh",
            json={"refresh_token": tokens["refresh_token"]},
        ).status_code
        == 401
    )


def test_profile_name_is_encrypted_and_returned(client, test_engine):
    tokens = login(client)
    headers = {"Authorization": f"Bearer {tokens['access_token']}"}

    updated = client.put(
        "/api/v1/users/me",
        headers=headers,
        json={"full_name": "  Ada Lovelace  "},
    )

    assert updated.status_code == 200
    assert updated.json()["full_name"] == "Ada Lovelace"
    with Session(test_engine) as db:
        user = db.scalar(select(User).where(User.email == USER["email"]))
        assert user.full_name_encrypted != "Ada Lovelace"
        assert decrypt_profile_name(user.full_name_encrypted) == "Ada Lovelace"
    assert client.get("/api/v1/users/me", headers=headers).json()["full_name"] == "Ada Lovelace"


@pytest.mark.parametrize("payload", [{}, {"full_name": None}, {"full_name": "  "}])
def test_profile_put_clears_omitted_null_or_empty_name(client, payload):
    tokens = login(client)
    headers = {"Authorization": f"Bearer {tokens['access_token']}"}
    client.put("/api/v1/users/me", headers=headers, json={"full_name": "Ada"})

    response = client.put("/api/v1/users/me", headers=headers, json=payload)

    assert response.status_code == 200
    assert response.json()["full_name"] is None


def test_profile_update_requires_encryption_key(client, monkeypatch):
    tokens = login(client)
    monkeypatch.setattr(settings, "profile_encryption_key", "")

    response = client.put(
        "/api/v1/users/me",
        headers={"Authorization": f"Bearer {tokens['access_token']}"},
        json={"full_name": "Ada"},
    )

    assert response.status_code == 503


def test_profile_update_requires_authentication(client):
    response = client.put("/api/v1/users/me", json={"full_name": "Ada"})
    assert response.status_code == 401


def test_corrupt_encrypted_profile_is_reported_as_server_error(client, test_engine):
    tokens = login(client)
    headers = {"Authorization": f"Bearer {tokens['access_token']}"}
    client.put("/api/v1/users/me", headers=headers, json={"full_name": "Ada"})
    with Session(test_engine) as db:
        user = db.scalar(select(User).where(User.email == USER["email"]))
        user.full_name_encrypted = "invalid-ciphertext"
        db.commit()

    response = client.get("/api/v1/users/me", headers=headers)

    assert response.status_code == 500


def test_tokens_are_not_interchangeable(client):
    tokens = login(client)
    headers = {"Authorization": f"Bearer {tokens['refresh_token']}"}
    assert client.get("/api/v1/users/me", headers=headers).status_code == 401
    bad = client.post("/api/v1/auth/refresh", json={"refresh_token": tokens["access_token"]})
    assert bad.status_code == 401
    assert client.get("/api/v1/users/me").status_code == 401


def test_auth_registration_login_profile_logout_integration(client):
    credentials = {"email": "lifecycle@example.com", "password": "secure123"}

    registered = client.post("/api/v1/auth/register", json=credentials)
    assert registered.status_code == 201

    logged_in = client.post("/api/v1/auth/login", json=credentials)
    assert logged_in.status_code == 200
    tokens = logged_in.json()
    headers = {"Authorization": f"Bearer {tokens['access_token']}"}

    updated = client.put(
        "/api/v1/users/me",
        headers=headers,
        json={"full_name": "MediScan Test"},
    )
    assert updated.status_code == 200
    assert updated.json()["full_name"] == "MediScan Test"
    assert client.get("/api/v1/users/me", headers=headers).json()["full_name"] == (
        "MediScan Test"
    )

    logged_out = client.post(
        "/api/v1/auth/logout",
        json={"refresh_token": tokens["refresh_token"]},
    )
    assert logged_out.status_code == 204
    assert (
        client.post(
            "/api/v1/auth/refresh",
            json={"refresh_token": tokens["refresh_token"]},
        ).status_code
        == 401
    )
