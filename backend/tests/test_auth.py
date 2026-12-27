import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import Session
from sqlalchemy.pool import StaticPool

from app.core.db import Base, get_db
from app.main import app

USER = {"email": "test@example.com", "password": "secret123"}


@pytest.fixture
def client():
    engine = create_engine(
        "sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool
    )
    Base.metadata.create_all(engine)

    def override():
        with Session(engine) as session:
            yield session

    app.dependency_overrides[get_db] = override
    yield TestClient(app)
    app.dependency_overrides.clear()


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


def test_me_and_refresh(client):
    tokens = login(client)
    headers = {"Authorization": f"Bearer {tokens['access_token']}"}
    assert client.get("/api/v1/users/me", headers=headers).json()["email"] == USER["email"]
    refreshed = client.post(
        "/api/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]}
    )
    assert refreshed.status_code == 200


def test_tokens_are_not_interchangeable(client):
    tokens = login(client)
    headers = {"Authorization": f"Bearer {tokens['refresh_token']}"}
    assert client.get("/api/v1/users/me", headers=headers).status_code == 401
    bad = client.post("/api/v1/auth/refresh", json={"refresh_token": tokens["access_token"]})
    assert bad.status_code == 401
    assert client.get("/api/v1/users/me").status_code == 401
