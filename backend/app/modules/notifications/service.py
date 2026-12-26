from datetime import datetime, timezone
from threading import Lock
from uuid import uuid4

from .schemas import (
    Device,
    DeviceRegistration,
    Notification,
    NotificationCreate,
    Reminder,
    ReminderCreate,
)


class NotificationService:
    def __init__(self) -> None:
        self._devices: dict[str, Device] = {}
        self._notifications: dict[str, Notification] = {}
        self._reminders: dict[str, Reminder] = {}
        self._lock = Lock()

    def register_device(self, data: DeviceRegistration) -> Device:
        with self._lock:
            existing = next(
                (device for device in self._devices.values() if device.token == data.token),
                None,
            )
            if existing:
                return existing
            device = Device(
                id=str(uuid4()),
                token=data.token,
                platform=data.platform,
                registered_at=datetime.now(timezone.utc),
            )
            self._devices[device.id] = device
            return device

    def list_devices(self) -> list[Device]:
        with self._lock:
            return list(self._devices.values())

    def create_notification(self, data: NotificationCreate) -> Notification:
        with self._lock:
            notification = Notification(
                id=str(uuid4()),
                title=data.title,
                body=data.body,
                created_at=datetime.now(timezone.utc),
            )
            self._notifications[notification.id] = notification
            return notification

    def list_notifications(self) -> list[Notification]:
        with self._lock:
            return sorted(
                self._notifications.values(),
                key=lambda item: item.created_at,
                reverse=True,
            )

    def mark_notification_read(self, notification_id: str) -> Notification | None:
        with self._lock:
            notification = self._notifications.get(notification_id)
            if notification is None:
                return None
            notification.read = True
            return notification

    def create_reminder(self, data: ReminderCreate) -> Reminder:
        with self._lock:
            reminder = Reminder(id=str(uuid4()), title=data.title, scheduled_at=data.scheduled_at)
            self._reminders[reminder.id] = reminder
            return reminder

    def list_reminders(self) -> list[Reminder]:
        with self._lock:
            return sorted(self._reminders.values(), key=lambda item: item.scheduled_at)

    def delete_reminder(self, reminder_id: str) -> bool:
        with self._lock:
            return self._reminders.pop(reminder_id, None) is not None
