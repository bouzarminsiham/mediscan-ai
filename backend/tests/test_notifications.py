from fastapi.testclient import TestClient

from app.main import app


client = TestClient(app)


def test_register_device_is_idempotent():
    payload = {"token": "test-device-token", "platform": "android"}
    first = client.post("/api/v1/devices", json=payload)
    second = client.post("/api/v1/devices", json=payload)

    assert first.status_code == 201
    assert second.status_code == 201
    assert first.json()["id"] == second.json()["id"]


def test_notification_read_lifecycle():
    created = client.post(
        "/api/v1/notifications",
        json={"title": "Conseil", "body": "Prenez rendez-vous avec un professionnel."},
    )
    assert created.status_code == 201

    notification_id = created.json()["id"]
    updated = client.patch(f"/api/v1/notifications/{notification_id}/read")
    assert updated.status_code == 200
    assert updated.json()["read"] is True


def test_reminder_create_and_delete():
    created = client.post(
        "/api/v1/reminders",
        json={"title": "Contrôle mensuel", "scheduled_at": "2030-01-15T09:30:00Z"},
    )
    assert created.status_code == 201

    reminder_id = created.json()["id"]
    deleted = client.delete(f"/api/v1/reminders/{reminder_id}")
    assert deleted.status_code == 204
