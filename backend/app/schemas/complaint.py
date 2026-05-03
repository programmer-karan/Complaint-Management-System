from pydantic import BaseModel
from typing import Optional, List
from datetime import datetime


class CreateComplaintRequest(BaseModel):
    title: str
    description: Optional[str] = None
    category: Optional[str] = "other"
    priority: Optional[str] = "medium"
    is_anonymous: Optional[bool] = False
    images: Optional[List[str]] = []
    files: Optional[List[str]] = []


class UpdateComplaintRequest(BaseModel):
    status: Optional[str] = None
    priority: Optional[str] = None
    assignee_id: Optional[str] = None
    category: Optional[str] = None


class AttachmentResponse(BaseModel):
    id: str
    filename: str
    url: str
    content_type: str
    file_size: Optional[int] = None
    uploaded_at: datetime

    class Config:
        from_attributes = True


class ComplaintListResponse(BaseModel):
    id: str
    title: str
    category: Optional[str] = None
    description: Optional[str] = None
    status: str
    priority: str
    is_anonymous: bool
    created_at: datetime
    updated_at: datetime
    reporter_name: Optional[str] = None
    assignee_name: Optional[str] = None

    class Config:
        from_attributes = True


class StatusHistoryItem(BaseModel):
    status: str
    timestamp: datetime
    note: Optional[str] = None


class ComplaintDetailResponse(ComplaintListResponse):
    attachments: List[AttachmentResponse] = []
    reporter_email: Optional[str] = None
    reporter_department: Optional[str] = None


class CreateMessageRequest(BaseModel):
    content: str
    attachment_url: Optional[str] = None


class MessageResponse(BaseModel):
    id: str
    sender_id: str
    sender_name: str
    content: str
    attachment_url: Optional[str] = None
    created_at: datetime
    is_mine: bool = False

    class Config:
        from_attributes = True
