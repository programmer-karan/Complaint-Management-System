from fastapi import APIRouter, UploadFile, File, Depends, BackgroundTasks, Request
import os
import uuid
import httpx
from typing import List, Dict
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select

from app.core.database import get_db
from app.core.security import get_current_user
from app.core.config import get_settings
from app.models.user import User
from app.models.complaint import Notification, Attachment, Message

router = APIRouter(prefix="/upload", tags=["upload"])
settings = get_settings()

UPLOAD_DIR = "uploads"
os.makedirs(UPLOAD_DIR, exist_ok=True)

async def upload_to_cloudinary(file_path: str, filename: str) -> str:
    cloud_name = settings.CLOUDINARY_CLOUD_NAME
    upload_preset = os.getenv("CLOUDINARY_UPLOAD_PRESET", "ml_default")
    
    if not cloud_name:
        raise Exception("Cloudinary not configured")
        
    url = f"https://api.cloudinary.com/v1_1/{cloud_name}/auto/upload"
    
    async with httpx.AsyncClient() as client:
        with open(file_path, "rb") as f:
            files = {"file": (filename, f)}
            data = {"upload_preset": upload_preset}
            response = await client.post(url, data=data, files=files)
            
            if response.status_code == 200:
                return response.json().get("secure_url")
            else:
                raise Exception(f"Cloudinary upload failed: {response.text}")

@router.post("/")
async def upload_files(
    request: Request,
    files: List[UploadFile] = File(...),
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user)
) -> Dict[str, List[str]]:
    urls = []
    failed_to_cloudinary = False
    
    for file in files:
        # Save locally first
        ext = file.filename.split('.')[-1] if '.' in file.filename else 'bin'
        local_filename = f"{uuid.uuid4()}.{ext}"
        local_path = os.path.join(UPLOAD_DIR, local_filename)
        
        with open(local_path, "wb") as out_file:
            content = await file.read()
            out_file.write(content)
            
        # Try to upload to Cloudinary
        try:
            cloud_url = await upload_to_cloudinary(local_path, file.filename)
            urls.append(cloud_url)
            # Remove local file if successful
            os.remove(local_path)
        except Exception as e:
            print(f"Cloudinary upload failed: {e}")
            failed_to_cloudinary = True
            base_url = str(request.base_url).rstrip("/")
            urls.append(f"{base_url}/uploads/{local_filename}")
            
    if failed_to_cloudinary:
        # Inform admins
        result = await db.execute(select(User).where(User.role == "admin"))
        admins = result.scalars().all()
        for admin in admins:
            notif = Notification(
                user_id=admin.id,
                title="Cloudinary Upload Failed",
                message=f"Cloudinary upload failed for user {user.full_name}. Files stored locally in placeholder.",
                type="system_alert"
            )
            db.add(notif)
        await db.commit()
        
    return {"urls": urls}

@router.post("/sync-cloudinary")
async def sync_cloudinary(
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user)
):
    if user.role != "admin":
        return {"error": "Unauthorized"}
        
    synced_count = 0
    failed_count = 0
    
    # Check attachments
    result = await db.execute(select(Attachment).where(Attachment.url.contains("/uploads/")))
    attachments = result.scalars().all()
    
    for att in attachments:
        # Extract the filename from the URL
        local_filename = att.url.split("/uploads/")[-1]
        local_path = os.path.join(UPLOAD_DIR, local_filename)
        if os.path.exists(local_path):
            try:
                cloud_url = await upload_to_cloudinary(local_path, att.filename)
                att.url = cloud_url
                synced_count += 1
                os.remove(local_path)
            except Exception as e:
                print(f"Sync failed for attachment {att.id}: {e}")
                failed_count += 1
                
    # Check messages
    result = await db.execute(select(Message).where(Message.attachment_url.contains("/uploads/")))
    messages = result.scalars().all()
    
    for msg in messages:
        # Extract the filename from the URL
        local_filename = msg.attachment_url.split("/uploads/")[-1]
        local_path = os.path.join(UPLOAD_DIR, local_filename)
        if os.path.exists(local_path):
            try:
                # We do not have filename here, guess from path
                filename = os.path.basename(local_path)
                cloud_url = await upload_to_cloudinary(local_path, filename)
                msg.attachment_url = cloud_url
                synced_count += 1
                os.remove(local_path)
            except Exception as e:
                print(f"Sync failed for message {msg.id}: {e}")
                failed_count += 1
                
    if synced_count > 0:
        await db.commit()
        
    return {
        "message": "Sync complete",
        "synced": synced_count,
        "failed": failed_count
    }
