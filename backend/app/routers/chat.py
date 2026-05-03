from typing import List
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, or_, and_
from sqlalchemy.orm import selectinload
from datetime import datetime

from app.core.database import get_db
from app.core.security import get_current_user
from app.models.user import User
from app.models.direct_message import DirectMessage
from app.models.complaint import Notification

router = APIRouter(prefix="/chat", tags=["chat"])


# ── Schemas ──────────────────────────────────────────────────────────────────

class SendMessageRequest(BaseModel):
    content: str


class DirectMessageResponse(BaseModel):
    id: str
    sender_id: str
    sender_name: str
    receiver_id: str
    receiver_name: str
    content: str
    is_read: bool
    created_at: datetime
    is_mine: bool


class ConversationSummary(BaseModel):
    user_id: str
    user_name: str
    user_email: str
    user_role: str
    last_message: str
    last_message_at: datetime
    unread_count: int


# ── Routes ───────────────────────────────────────────────────────────────────


@router.get("/admin-info")
async def get_admin_info(
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Returns the admin user's ID and name so users can start a chat."""
    admin_res = await db.execute(
        select(User).where(User.role == "admin").limit(1)
    )
    admin = admin_res.scalar_one_or_none()
    if not admin:
        raise HTTPException(status_code=404, detail="No admin found")
    return {"id": str(admin.id), "name": admin.full_name, "email": admin.email}


@router.get("/conversations", response_model=List[ConversationSummary])
async def list_conversations(
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Admin: list all non-admin users as conversations. User: returns the admin."""
    if current_user.role in ("admin", "staff"):
        # List ALL non-admin, non-staff users as potential conversations
        users_res = await db.execute(
            select(User).where(
                User.role.not_in(["admin", "staff"]),
                User.id != current_user.id,
            ).order_by(User.full_name)
        )
        all_users = users_res.scalars().all()

        result = []
        for other in all_users:
            # Get last message (between this user and ANY admin/staff)
            last_msg_res = await db.execute(
                select(DirectMessage)
                .join(User, or_(
                    DirectMessage.sender_id == User.id,
                    DirectMessage.receiver_id == User.id
                ))
                .where(
                    or_(
                        and_(
                            DirectMessage.sender_id == other.id,
                            User.role.in_(["admin", "staff"])
                        ),
                        and_(
                            DirectMessage.receiver_id == other.id,
                            User.role.in_(["admin", "staff"])
                        ),
                    )
                )
                .order_by(DirectMessage.created_at.desc())
                .limit(1)
            )
            last_msg = last_msg_res.scalar_one_or_none()

            # Get unread count (messages from user to any admin that are unread)
            unread_res = await db.execute(
                select(DirectMessage).where(
                    DirectMessage.sender_id == other.id,
                    DirectMessage.is_read == False,  # noqa: E712
                )
            )
            unread = len(unread_res.scalars().all())

            result.append(ConversationSummary(
                user_id=str(other.id),
                user_name=other.full_name,
                user_email=other.email,
                user_role=other.role,
                last_message=last_msg.content if last_msg else "No messages yet",
                last_message_at=last_msg.created_at if last_msg else other.created_at,
                unread_count=unread,
            ))

        # Sort: unread first, then by last message date
        result.sort(key=lambda c: (-(c.unread_count > 0), -c.last_message_at.timestamp()))
        return result
    else:
        # Non-admin: always return the admin as the one conversation
        admin_res = await db.execute(
            select(User).where(User.role == "admin").limit(1)
        )
        admin = admin_res.scalar_one_or_none()
        if not admin:
            return []

        last_msg_res = await db.execute(
            select(DirectMessage)
            .where(
                or_(
                    and_(
                        DirectMessage.sender_id == current_user.id,
                        DirectMessage.receiver_id == admin.id,
                    ),
                    and_(
                        DirectMessage.sender_id == admin.id,
                        DirectMessage.receiver_id == current_user.id,
                    ),
                )
            )
            .order_by(DirectMessage.created_at.desc())
            .limit(1)
        )
        last_msg = last_msg_res.scalar_one_or_none()

        unread_res = await db.execute(
            select(DirectMessage).where(
                DirectMessage.sender_id == admin.id,
                DirectMessage.receiver_id == current_user.id,
                DirectMessage.is_read == False,  # noqa: E712
            )
        )
        unread = len(unread_res.scalars().all())

        return [
            ConversationSummary(
                user_id=str(admin.id),
                user_name=admin.full_name,
                user_email=admin.email,
                user_role=admin.role,
                last_message=last_msg.content if last_msg else "Start a conversation!",
                last_message_at=last_msg.created_at if last_msg else admin.created_at,
                unread_count=unread,
            )
        ]


@router.get("/{other_user_id}/messages", response_model=List[DirectMessageResponse])
async def get_messages(
    other_user_id: UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    # Verify other user exists
    other_res = await db.execute(select(User).where(User.id == other_user_id))
    other = other_res.scalar_one_or_none()
    if not other:
        raise HTTPException(status_code=404, detail="User not found")

    # Non-admin can only chat with admin
    if current_user.role not in ("admin", "staff") and other.role not in ("admin", "staff"):
        raise HTTPException(status_code=403, detail="Users can only chat with admin")

    # Fetch all messages between the user and ANY admin
    if current_user.role in ("admin", "staff"):
        # Admin viewing user's messages
        result = await db.execute(
            select(DirectMessage)
            .options(selectinload(DirectMessage.sender), selectinload(DirectMessage.receiver))
            .where(
                or_(
                    DirectMessage.sender_id == other_user_id,
                    DirectMessage.receiver_id == other_user_id,
                )
            )
            .order_by(DirectMessage.created_at.asc())
        )
    else:
        # User viewing their messages with admin
        result = await db.execute(
            select(DirectMessage)
            .options(selectinload(DirectMessage.sender), selectinload(DirectMessage.receiver))
            .where(
                or_(
                    and_(
                        DirectMessage.sender_id == current_user.id,
                        DirectMessage.receiver_id == other_user_id,
                    ),
                    and_(
                        DirectMessage.sender_id == other_user_id,
                        DirectMessage.receiver_id == current_user.id,
                    ),
                )
            )
            .order_by(DirectMessage.created_at.asc())
        )
    
    messages = result.scalars().all()

    # Mark incoming messages as read
    for m in messages:
        if m.sender_id == other_user_id and not m.is_read:
            m.is_read = True
    await db.commit()

    return [
        DirectMessageResponse(
            id=str(m.id),
            sender_id=str(m.sender_id),
            sender_name=m.sender.full_name,
            receiver_id=str(m.receiver_id),
            receiver_name=m.receiver.full_name,
            content=m.content,
            is_read=m.is_read,
            created_at=m.created_at,
            is_mine=(m.sender_id == current_user.id),
        )
        for m in messages
    ]


@router.post("/{other_user_id}/messages", response_model=DirectMessageResponse, status_code=201)
async def send_message(
    other_user_id: UUID,
    body: SendMessageRequest,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    # Verify other user exists
    other_res = await db.execute(select(User).where(User.id == other_user_id))
    other = other_res.scalar_one_or_none()
    if not other:
        raise HTTPException(status_code=404, detail="User not found")

    # Non-admin can only message admin
    if current_user.role not in ("admin", "staff") and other.role not in ("admin", "staff"):
        raise HTTPException(status_code=403, detail="Users can only message admin")

    msg = DirectMessage(
        sender_id=current_user.id,
        receiver_id=other_user_id,
        content=body.content,
    )
    db.add(msg)

    # Create an in-app notification for the receiver
    notif = Notification(
        user_id=other_user_id,
        title=f"New Message from {current_user.full_name}",
        message=body.content[:80] + ("..." if len(body.content) > 80 else ""),
        type="message",
    )
    db.add(notif)

    await db.commit()
    await db.refresh(msg)

    return DirectMessageResponse(
        id=str(msg.id),
        sender_id=str(msg.sender_id),
        sender_name=current_user.full_name,
        receiver_id=str(msg.receiver_id),
        receiver_name=other.full_name,
        content=msg.content,
        is_read=msg.is_read,
        created_at=msg.created_at,
        is_mine=True,
    )
