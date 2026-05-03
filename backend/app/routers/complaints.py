from typing import Optional, List
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from sqlalchemy.orm import selectinload

from app.core.database import get_db
from app.core.security import get_current_user
from app.models.user import User
from app.models.complaint import Complaint, Attachment, Message, Notification
from app.schemas.complaint import (
    CreateComplaintRequest, UpdateComplaintRequest,
    ComplaintListResponse, ComplaintDetailResponse,
    AttachmentResponse, CreateMessageRequest, MessageResponse,
)

router = APIRouter(prefix="/complaints", tags=["complaints"])


@router.get("/", response_model=List[ComplaintListResponse])
async def list_complaints(
    status_filter: Optional[str] = Query(None, alias="status"),
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
):
    query = select(Complaint).options(
        selectinload(Complaint.reporter),
        selectinload(Complaint.assignee),
    )

    # Students see only their own; staff/workers see assigned + all; admins see all
    if user.role == "student":
        query = query.where(Complaint.reporter_id == user.id)
    elif user.role in ("staff", "worker"):
        # Staff and workers see complaints assigned to them
        query = query.where(Complaint.assignee_id == user.id)

    if status_filter:
        query = query.where(Complaint.status == status_filter)

    query = query.order_by(Complaint.created_at.desc())
    result = await db.execute(query)
    complaints = result.scalars().all()

    return [
        ComplaintListResponse(
            id=str(c.id),
            title=c.title,
            category=c.category,
            description=c.description,
            status=c.status,
            priority=c.priority,
            is_anonymous=c.is_anonymous,
            created_at=c.created_at,
            updated_at=c.updated_at,
            reporter_name=c.reporter.full_name if c.reporter and not c.is_anonymous else None,
            assignee_name=c.assignee.full_name if c.assignee else None,
        )
        for c in complaints
    ]


@router.post("/", response_model=ComplaintListResponse, status_code=201)
async def create_complaint(
    body: CreateComplaintRequest,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
):
    complaint = Complaint(
        title=body.title,
        description=body.description,
        category=body.category,
        priority=body.priority,
        is_anonymous=body.is_anonymous,
        reporter_id=user.id,
    )
    db.add(complaint)
    await db.flush()

    # Save Cloudinary URLs as attachments
    for url in (body.images or []):
        filename = url.split("/")[-1] if "/" in url else "image"
        att = Attachment(
            complaint_id=complaint.id,
            filename=filename,
            url=url,
            content_type="image",
        )
        db.add(att)

    for url in (body.files or []):
        filename = url.split("/")[-1] if "/" in url else "file"
        att = Attachment(
            complaint_id=complaint.id,
            filename=filename,
            url=url,
            content_type="document",
        )
        db.add(att)

    await db.commit()
    await db.refresh(complaint)

    return ComplaintListResponse(
        id=str(complaint.id),
        title=complaint.title,
        category=complaint.category,
        description=complaint.description,
        status=complaint.status,
        priority=complaint.priority,
        is_anonymous=complaint.is_anonymous,
        created_at=complaint.created_at,
        updated_at=complaint.updated_at,
        reporter_name=user.full_name if not complaint.is_anonymous else None,
    )


@router.get("/{complaint_id}", response_model=ComplaintDetailResponse)
async def get_complaint(
    complaint_id: UUID,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
):
    result = await db.execute(
        select(Complaint)
        .where(Complaint.id == complaint_id)
        .options(
            selectinload(Complaint.attachments),
            selectinload(Complaint.reporter),
            selectinload(Complaint.assignee),
        )
    )
    complaint = result.scalar_one_or_none()
    if not complaint:
        raise HTTPException(status_code=404, detail="Complaint not found")

    # Students can only view their own; staff/workers can view assigned
    if user.role == "student" and complaint.reporter_id != user.id:
        raise HTTPException(status_code=403, detail="Not authorized")
    if user.role in ("staff", "worker") and complaint.assignee_id != user.id and complaint.reporter_id != user.id:
        raise HTTPException(status_code=403, detail="Not authorized")

    return ComplaintDetailResponse(
        id=str(complaint.id),
        title=complaint.title,
        category=complaint.category,
        description=complaint.description,
        status=complaint.status,
        priority=complaint.priority,
        is_anonymous=complaint.is_anonymous,
        created_at=complaint.created_at,
        updated_at=complaint.updated_at,
        reporter_name=complaint.reporter.full_name if complaint.reporter and not complaint.is_anonymous else None,
        reporter_email=complaint.reporter.email if complaint.reporter and not complaint.is_anonymous else None,
        reporter_department=complaint.reporter.department if complaint.reporter else None,
        assignee_name=complaint.assignee.full_name if complaint.assignee else None,
        attachments=[
            AttachmentResponse(
                id=str(a.id),
                filename=a.filename,
                url=a.url,
                content_type=a.content_type,
                file_size=a.file_size,
                uploaded_at=a.uploaded_at,
            )
            for a in complaint.attachments
        ],
    )


@router.patch("/{complaint_id}", response_model=ComplaintListResponse)
async def update_complaint(
    complaint_id: UUID,
    body: UpdateComplaintRequest,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
):
    result = await db.execute(
        select(Complaint)
        .where(Complaint.id == complaint_id)
        .options(selectinload(Complaint.reporter), selectinload(Complaint.assignee))
    )
    complaint = result.scalar_one_or_none()
    if not complaint:
        raise HTTPException(status_code=404, detail="Complaint not found")

    # Only admins/staff can update status; students can only update their own draft
    if user.role == "student" and complaint.reporter_id != user.id:
        raise HTTPException(status_code=403, detail="Not authorized")

    old_status = complaint.status

    if body.status:
        complaint.status = body.status
    if body.priority:
        complaint.priority = body.priority
    if body.category:
        complaint.category = body.category
    if body.assignee_id:
        complaint.assignee_id = UUID(body.assignee_id)

    await db.commit()
    await db.refresh(complaint)

    # Create notification on status change
    if body.status and body.status != old_status:
        notif = Notification(
            user_id=complaint.reporter_id,
            complaint_id=complaint.id,
            title=f"Status Update: {body.status.replace('_', ' ').title()}",
            message=f'Your complaint "{complaint.title}" status changed to {body.status}.',
            type="status_update",
        )
        db.add(notif)
        await db.commit()

    return ComplaintListResponse(
        id=str(complaint.id),
        title=complaint.title,
        category=complaint.category,
        description=complaint.description,
        status=complaint.status,
        priority=complaint.priority,
        is_anonymous=complaint.is_anonymous,
        created_at=complaint.created_at,
        updated_at=complaint.updated_at,
        reporter_name=complaint.reporter.full_name if complaint.reporter and not complaint.is_anonymous else None,
        assignee_name=complaint.assignee.full_name if complaint.assignee else None,
    )


# ── Messages (Chat) ──────────────────────────────────────────────────────────


@router.get("/{complaint_id}/messages", response_model=List[MessageResponse])
async def get_messages(
    complaint_id: UUID,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
):
    # Verify access
    result = await db.execute(select(Complaint).where(Complaint.id == complaint_id))
    complaint = result.scalar_one_or_none()
    if not complaint:
        raise HTTPException(status_code=404, detail="Complaint not found")
    if user.role == "student" and complaint.reporter_id != user.id:
        raise HTTPException(status_code=403, detail="Not authorized")

    result = await db.execute(
        select(Message)
        .where(Message.complaint_id == complaint_id)
        .options(selectinload(Message.sender))
        .order_by(Message.created_at.asc())
    )
    messages = result.scalars().all()

    return [
        MessageResponse(
            id=str(m.id),
            sender_id=str(m.sender_id),
            sender_name=m.sender.full_name,
            content=m.content,
            attachment_url=m.attachment_url,
            created_at=m.created_at,
            is_mine=(m.sender_id == user.id),
        )
        for m in messages
    ]


@router.post("/{complaint_id}/messages", response_model=MessageResponse, status_code=201)
async def send_message(
    complaint_id: UUID,
    body: CreateMessageRequest,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
):
    # Verify access
    result = await db.execute(select(Complaint).where(Complaint.id == complaint_id))
    complaint = result.scalar_one_or_none()
    if not complaint:
        raise HTTPException(status_code=404, detail="Complaint not found")
    if user.role == "student" and complaint.reporter_id != user.id:
        raise HTTPException(status_code=403, detail="Not authorized")

    message = Message(
        complaint_id=complaint_id,
        sender_id=user.id,
        content=body.content,
        attachment_url=body.attachment_url,
    )
    db.add(message)

    # Notify the other party
    notify_user_id = (
        complaint.assignee_id if user.id == complaint.reporter_id else complaint.reporter_id
    )
    if notify_user_id:
        notif = Notification(
            user_id=notify_user_id,
            complaint_id=complaint_id,
            title="New Message",
            message=f'{user.full_name} sent a message on "{complaint.title}".',
            type="message",
        )
        db.add(notif)

    await db.commit()
    await db.refresh(message)

    return MessageResponse(
        id=str(message.id),
        sender_id=str(message.sender_id),
        sender_name=user.full_name,
        content=message.content,
        attachment_url=message.attachment_url,
        created_at=message.created_at,
        is_mine=True,
    )
