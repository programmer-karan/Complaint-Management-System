"""
Seed script: creates a default admin user and sample data for development.
Run with: python -m app.seed
"""
import asyncio
from app.core.database import engine, async_session
from app.core.security import hash_password
from app.models.user import Base, User
from app.models.complaint import Complaint, Attachment, Notification


async def seed():
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    async with async_session() as db:
        from sqlalchemy import select

        # Check if admin already exists
        result = await db.execute(select(User).where(User.email == "headadmin@giet.com"))
        if result.scalar_one_or_none():
            print("Seed data already exists. Skipping.")
            return

        # ── Users ────────────────────────────────────────────────────────
        admin = User(
            full_name="Head Admin",
            email="headadmin@giet.com",
            password_hash=hash_password("sst@2307"),
            department="Estates",
            role="admin",
        )
        db.add_all([admin])
        await db.commit()

    print("✅ Seed data created successfully!")
    print("   Admin:   headadmin@giet.com / sst@2307")



if __name__ == "__main__":
    asyncio.run(seed())
