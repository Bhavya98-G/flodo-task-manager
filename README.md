# Flodo — Task Management Application

A professional full-stack task management application with **Docker Compose** orchestration, featuring a **FastAPI** backend with **PostgreSQL** and a **Flutter Web** frontend.

---

## ✨ Features

### Core
- ✅ **CRUD Operations** – Create, Read, Update, Delete tasks
- ✅ **Blocked-By Relationship** – Self-referential task dependencies (Task B is blocked by Task A)
- ✅ **Visual Blocked State** – Greyed out tasks with lock icon when blocked by an incomplete task
- ✅ **Status Management** – Todo → In Progress → Done workflow
- ✅ **Priority Levels** – Low, Medium, High with color-coded badges

### Polish
- ✅ **2-Second Save Delay** – Simulated loading with disabled Save button (no double-submit)
- ✅ **Draft Persistence** – Form state is auto-saved as you type; restored when you return
- ✅ **Debounced Search** – 400ms debounce on the search bar (autocomplete endpoint available)
- ✅ **Stats Dashboard** – Real-time counters for Todo, Active, Done tasks
- ✅ **Status Filters** – Quick filter chips for All / Todo / In Progress / Done

### Design
- ✅ **Premium Dark Theme** – Deep space purple palette with glassmorphism cards
- ✅ **Smooth Animations** – Fade-ins, slide transitions, hover effects, elastic FAB
- ✅ **Google Fonts (Inter)** – Modern, clean typography
- ✅ **Responsive Layout** – Adapts to mobile and desktop viewports

---

## 🏗️ Architecture

```
/flodo
├── /backend                 # Python FastAPI API
│   ├── app/
│   │   ├── __init__.py
│   │   ├── main.py          # FastAPI app + endpoints
│   │   ├── models.py        # SQLAlchemy ORM models
│   │   ├── schemas.py       # Pydantic request/response schemas
│   │   ├── crud.py          # Database operations
│   │   └── database.py      # DB engine + session config
│   ├── requirements.txt
│   └── Dockerfile
├── /frontend                # Flutter Web app
│   ├── lib/
│   │   ├── main.dart        # App entry point
│   │   ├── models/          # Data models
│   │   ├── services/        # API communication layer
│   │   ├── providers/       # State management (Provider)
│   │   ├── screens/         # Home + Task Form screens
│   │   ├── widgets/         # Reusable UI components
│   │   └── theme/           # App theme + design tokens
│   ├── web/
│   ├── nginx.conf
│   ├── pubspec.yaml
│   └── Dockerfile
├── docker-compose.yml
└── README.md
```

### Data Flow
```
Flutter Web (Port 8080) → Nginx Reverse Proxy → FastAPI (Port 8000) → PostgreSQL (Port 5432)
```

---

## 🚀 Quick Start

### Prerequisites
- [Docker](https://docs.docker.com/get-docker/) and [Docker Compose](https://docs.docker.com/compose/install/) installed

### Run Everything

```bash
docker-compose up --build
```

This will:
1. Start **PostgreSQL 15** with persistent volume
2. Build and start the **FastAPI** backend on port `8000`
3. Build the **Flutter Web** app and serve via **Nginx** on port `8080`

### Access
| Service  | URL                        |
|----------|----------------------------|
| Frontend | http://localhost:8080       |
| API      | http://localhost:8000       |
| API Docs | http://localhost:8000/docs  |
| Database | localhost:5432              |

### Stop
```bash
docker-compose down
```

To also destroy the database volume:
```bash
docker-compose down -v
```

---

## 📡 API Endpoints

| Method   | Endpoint            | Description                |
|----------|---------------------|----------------------------|
| `GET`    | `/health`           | Health check               |
| `GET`    | `/tasks`            | List all tasks             |
| `GET`    | `/tasks/search`     | Autocomplete search        |
| `GET`    | `/tasks/{id}`       | Get single task            |
| `POST`   | `/tasks`            | Create a task              |
| `PUT`    | `/tasks/{id}`       | Update a task              |
| `DELETE` | `/tasks/{id}`       | Delete a task              |
| `GET`    | `/drafts/{client}`  | Retrieve draft             |
| `POST`   | `/drafts/{client}`  | Save draft                 |
| `DELETE` | `/drafts/{client}`  | Clear draft                |

---

## 🧪 Development (Without Docker)

### Backend
```bash
cd backend
pip install -r requirements.txt
# Make sure PostgreSQL is running on localhost:5432
uvicorn app.main:app --reload --port 8000
```

### Frontend
```bash
cd frontend
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000
```

---

## 🔑 Key Implementation Details

### Blocked-By Logic
- A task has a `blocked_by_id` foreign key pointing to another task
- The backend computes `is_blocked = true` if the blocker's status ≠ "Done"
- The frontend renders blocked tasks at 50% opacity with a 🔒 lock icon
- When the blocker is marked Done, the blocked task automatically unblocks

### 2-Second Delay
- Implemented in the `TaskProvider` (repository layer)
- The Save button shows a spinner and is **disabled** during the delay
- Prevents double-submission (debouncing)

### Draft Feature
- As you type, the form auto-saves to the backend via debounced POST
- When you navigate to "New Task", any saved draft is restored
- Draft is **cleared only** after a successful task creation
- "Clear Draft" button available in the form header

---

## 📋 Tech Stack

| Layer     | Technology                    |
|-----------|-------------------------------|
| Frontend  | Flutter 3.22 (Web)            |
| State     | Provider (ChangeNotifier)     |
| Backend   | Python 3.11 + FastAPI         |
| ORM       | SQLAlchemy 2.0                |
| Database  | PostgreSQL 15                 |
| Proxy     | Nginx (Alpine)                |
| Container | Docker + Docker Compose       |
