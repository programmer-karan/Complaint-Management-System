# Campus Grievance Management System (CMS)

A comprehensive cross-platform application for managing campus grievances effectively. The project consists of a high-performance Python/FastAPI backend and a fluid mobile-first Flutter frontend.

## 🚀 Tech Stack

### Backend
- **Framework**: FastAPI (Python)
- **Database**: PostgreSQL with asyncpg & SQLAlchemy ORM
- **Caching**: Redis
- **Authentication**: JWT & Passlib (bcrypt)
- **Migrations**: Alembic
- **Deployment**: Docker & Docker Compose

### Frontend
- **Framework**: Flutter (Dart)
- **State Management**: Riverpod
- **Routing**: GoRouter
- **Networking**: Dio
- **Local Storage**: Flutter Secure Storage
- **Media**: Image/File Picker & Image Compression

---

## ⚙️ Prerequisites

- Docker and Docker Compose
- Python 3.10+
- Flutter SDK 3.11.4+
- PostgreSQL (if running locally without Docker)
- Redis (if running locally without Docker)

---

## 🛠️ Getting Started

### Backend Setup

1. **Environment Variables**: Configure your database and Redis URLs in the `docker-compose.yml` or within an `.env` file in the `backend` directory.
2. **Start the Database and Redis**:
   ```bash
   docker-compose up -d db redis
   ```
3. **Run Migrations**:
   ```bash
   cd backend
   alembic upgrade head
   ```
4. **Start the API Server**:
   ```bash
   docker-compose up -d backend
   # Alternatively, for local development:
   # uvicorn app.main:app --reload
   ```

### Frontend Setup

1. **Install Dependencies**:
   ```bash
   cd frontend
   flutter pub get
   ```
2. **Configuration**: Set up the `api_config.dart` to point to the backend URL (`http://localhost:8000` for local dev).
3. **Run the App**:
   ```bash
   flutter run
   ```

---

## 📦 Features
- **Role-Based Access Control**: Different views and capabilities for Students, Administrators, and Staff.
- **Real-Time Updates**: Instant syncing for complaint statuses and chat threads via Redis.
- **Media Uploads**: Attach images and documents to complaints.
- **Secure Architecture**: JWT-based authentication with bcrypt hashing.

---

## 📜 License
This project is licensed under the MIT License.
