from typing import Optional, List
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func

from app.core.database import get_db
from app.core.security import get_current_user, require_role
from app.models.user import User
from app.models.complaint import Complaint
from app.schemas.admin import (
    UserListResponse, UpdateUserRequest, AnalyticsResponse, CreateUserRequest
)
from app.core.security import hash_password

router = APIRouter(prefix="/admin", tags=["admin"])


@router.get("/staff-stats")
async def get_staff_stats(
    db: AsyncSession = Depends(get_db),
    user: User = require_role("staff", "worker"),
):
    assigned = await db.scalar(
        select(func.count(Complaint.id)).where(Complaint.assignee_id == user.id)
    )
    resolved = await db.scalar(
        select(func.count(Complaint.id)).where(
            Complaint.assignee_id == user.id, Complaint.status == "resolved"
        )
    )
    pending = await db.scalar(
        select(func.count(Complaint.id)).where(
            Complaint.assignee_id == user.id, Complaint.status == "pending"
        )
    )
    in_progress = await db.scalar(
        select(func.count(Complaint.id)).where(
            Complaint.assignee_id == user.id, Complaint.status == "in_progress"
        )
    )
    return {
        "assigned_total": assigned or 0,
        "resolved": resolved or 0,
        "pending": pending or 0,
        "in_progress": in_progress or 0,
    }


@router.get("/analytics", response_model=AnalyticsResponse)
async def get_analytics(
    db: AsyncSession = Depends(get_db),
    user: User = require_role("admin", "staff"),
):
    # Total complaints
    total = await db.scalar(select(func.count(Complaint.id)))

    # By status
    active = await db.scalar(
        select(func.count(Complaint.id)).where(Complaint.status == "in_progress")
    )
    resolved = await db.scalar(
        select(func.count(Complaint.id)).where(Complaint.status == "resolved")
    )
    pending = await db.scalar(
        select(func.count(Complaint.id)).where(Complaint.status == "pending")
    )

    # By category
    cat_result = await db.execute(
        select(Complaint.category, func.count(Complaint.id))
        .group_by(Complaint.category)
    )
    categories = {row[0] or "other": row[1] for row in cat_result.all()}

    # By priority with resolved counts
    priority_result = await db.execute(
        select(
            Complaint.priority,
            func.count(Complaint.id),
            func.count(Complaint.id).filter(Complaint.status == "resolved"),
        ).group_by(Complaint.priority)
    )
    priority_stats = {
        row[0]: {"total": row[1], "resolved": row[2]}
        for row in priority_result.all()
    }

    return AnalyticsResponse(
        total_complaints=total or 0,
        active_complaints=active or 0,
        resolved_complaints=resolved or 0,
        pending_complaints=pending or 0,
        categories=categories,
        priority_stats=priority_stats,
    )


@router.get("/users", response_model=List[UserListResponse])
async def list_users(
    role: Optional[str] = Query(None),
    search: Optional[str] = Query(None),
    db: AsyncSession = Depends(get_db),
    user: User = require_role("admin"),
):
    query = select(User)

    if role:
        query = query.where(User.role == role)
    if search:
        query = query.where(
            User.full_name.ilike(f"%{search}%") | User.email.ilike(f"%{search}%")
        )

    query = query.order_by(User.created_at.desc())
    result = await db.execute(query)
    users = result.scalars().all()

    # Get active complaint counts
    user_ids = [u.id for u in users]
    complaint_counts = {}
    if user_ids:
        count_result = await db.execute(
            select(Complaint.reporter_id, func.count(Complaint.id))
            .where(
                Complaint.reporter_id.in_(user_ids),
                Complaint.status.in_(["pending", "in_progress"]),
            )
            .group_by(Complaint.reporter_id)
        )
        complaint_counts = {row[0]: row[1] for row in count_result.all()}

    return [
        UserListResponse(
            id=str(u.id),
            full_name=u.full_name,
            email=u.email,
            role=u.role,
            department=u.department,
            is_active=u.is_active,
            created_at=u.created_at,
            active_complaints=complaint_counts.get(u.id, 0),
        )
        for u in users
    ]


@router.post("/users", response_model=UserListResponse, status_code=201)
async def create_user(
    body: CreateUserRequest,
    db: AsyncSession = Depends(get_db),
    admin: User = require_role("admin"),
):
    result = await db.execute(select(User).where(User.email == body.email))
    if result.scalar_one_or_none():
        raise HTTPException(status_code=409, detail="Email already registered")

    user = User(
        full_name=body.name,
        email=body.email,
        password_hash=hash_password(body.password),
        department=body.department,
        phone=body.phone,
        role=body.role,
    )
    db.add(user)
    await db.commit()
    await db.refresh(user)

    return UserListResponse(
        id=str(user.id),
        full_name=user.full_name,
        email=user.email,
        role=user.role,
        department=user.department,
        is_active=user.is_active,
        created_at=user.created_at,
        active_complaints=0,
    )


@router.patch("/users/{user_id}", response_model=UserListResponse)
async def update_user(
    user_id: UUID,
    body: UpdateUserRequest,
    db: AsyncSession = Depends(get_db),
    admin: User = require_role("admin"),
):
    result = await db.execute(select(User).where(User.id == user_id))
    target = result.scalar_one_or_none()
    if not target:
        raise HTTPException(status_code=404, detail="User not found")

    if body.role:
        target.role = body.role
    if body.is_active is not None:
        target.is_active = body.is_active
    if body.department:
        target.department = body.department

    await db.commit()
    await db.refresh(target)

    return UserListResponse(
        id=str(target.id),
        full_name=target.full_name,
        email=target.email,
        role=target.role,
        department=target.department,
        is_active=target.is_active,
        created_at=target.created_at,
    )
