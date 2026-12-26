from datetime import datetime
from enum import Enum

from pydantic import BaseModel, Field


class Platform(str, Enum):
    android = "android"
    ios = "ios"
    web = "web"


class DeviceRegistration(BaseModel):
    token: str = Field(min_length=1, max_length=2048)
    platform: Platform


class Device(DeviceRegistration):
    id: str
    registered_at: datetime


class NotificationCreate(BaseModel):
    title: str = Field(min_length=1, max_length=120)
    body: str = Field(min_length=1, max_length=1000)


class Notification(NotificationCreate):
    id: str
    read: bool = False
    created_at: datetime


class ReminderCreate(BaseModel):
    title: str = Field(min_length=1, max_length=120)
    scheduled_at: datetime


class Reminder(ReminderCreate):
    id: str
    enabled: bool = True
