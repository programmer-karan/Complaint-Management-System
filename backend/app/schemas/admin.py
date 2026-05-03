from pydantic import BaseModel
from typing import Optional, List
from datetime import datetime


class NotificationResponse(BaseModel):
    id: str
    title: str
    message: str
    type: str
    is_read: bool
    complaint_id: Optional[str] = None
    created_at: datetime

    class Config:
        from_attributes = True


class NotificationListResponse(BaseModel):
    notifications: List[NotificationResponse]
    unread_count: int


class CreateUserRequest(BaseModel):
    name: str
    email: str
    password: str
    department: Optional[str] = None
    phone: Optional[str] = None
    role: str



class UserListResponse(BaseModel):
    id: str
    full_name: str
    email: str
    role: str
    department: Optional[str] = None
    is_active: bool
    created_at: datetime
    active_complaints: int = 0

    class Config:
        from_attributes = True


class UpdateUserRequest(BaseModel):
    role: Optional[str] = None
    is_active: Optional[bool] = None
    department: Optional[str] = None


class AnalyticsResponse(BaseModel):
    total_complaints: int
    active_complaints: int
    resolved_complaints: int
    pending_complaints: int
    categories: dict
    priority_stats: dict
