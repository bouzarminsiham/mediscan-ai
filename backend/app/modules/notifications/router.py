from fastapi import APIRouter, HTTPException, status

from .schemas import (
    Device,
    DeviceRegistration,
    Notification,
    NotificationCreate,
    Reminder,
    ReminderCreate,
)
from .service import NotificationService

router = APIRouter(prefix="", tags=["notifications"])
service = NotificationService()


@router.post("/devices", response_model=Device, status_code=status.HTTP_201_CREATED)
def register_device(data: DeviceRegistration) -> Device:
    return service.register_device(data)


@router.get("/devices", response_model=list[Device])
def list_devices() -> list[Device]:
    return service.list_devices()


@router.post("/notifications", response_model=Notification, status_code=status.HTTP_201_CREATED)
def create_notification(data: NotificationCreate) -> Notification:
    return service.create_notification(data)


@router.get("/notifications", response_model=list[Notification])
def list_notifications() -> list[Notification]:
    return service.list_notifications()


@router.patch("/notifications/{notification_id}/read", response_model=Notification)
def mark_notification_read(notification_id: str) -> Notification:
    notification = service.mark_notification_read(notification_id)
    if notification is None:
        raise HTTPException(status_code=404, detail="Notification not found")
    return notification


@router.post("/reminders", response_model=Reminder, status_code=status.HTTP_201_CREATED)
def create_reminder(data: ReminderCreate) -> Reminder:
    return service.create_reminder(data)


@router.get("/reminders", response_model=list[Reminder])
def list_reminders() -> list[Reminder]:
    return service.list_reminders()


@router.delete("/reminders/{reminder_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_reminder(reminder_id: str) -> None:
    if not service.delete_reminder(reminder_id):
        raise HTTPException(status_code=404, detail="Reminder not found")
