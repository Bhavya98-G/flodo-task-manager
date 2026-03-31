"""FastAPI application entry point."""
from fastapi import FastAPI, Depends, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy.orm import Session
from typing import Optional, List

from .database import engine, get_db, Base
from .models import Task, TaskStatus
from .schemas import TaskCreate, TaskUpdate, TaskResponse, TaskListResponse, DraftData
from . import crud

# Create database tables
Base.metadata.create_all(bind=engine)

app = FastAPI(
    title="Flodo Task Manager API",
    description="A professional task management API with blocked-by relationships",
    version="1.0.0",
)

# CORS – allow Flutter web & local dev
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ─── In-memory draft storage (per-session, simple demo) ───
_drafts: dict[str, dict] = {}


def _task_to_response(task: Task, db: Session) -> TaskResponse:
    """Convert a Task ORM model to a TaskResponse, computing is_blocked."""
    is_blocked = False
    if task.blocked_by_id is not None:
        blocker = crud.get_task(db, task.blocked_by_id)
        if blocker and blocker.status != TaskStatus.DONE.value:
            is_blocked = True

    return TaskResponse(
        id=task.id,
        title=task.title,
        description=task.description,
        status=task.status,
        priority=task.priority,
        blocked_by_id=task.blocked_by_id,
        created_at=task.created_at,
        updated_at=task.updated_at,
        is_blocked=is_blocked,
    )


# ─── Health Check ───
@app.get("/health")
def health_check():
    return {"status": "ok", "service": "flodo-backend"}


# ─── Task Endpoints ───

@app.get("/tasks", response_model=TaskListResponse)
def list_tasks(
    search: Optional[str] = Query(None, description="Search filter"),
    db: Session = Depends(get_db),
):
    """List all tasks, optionally filtered by a search string."""
    tasks = crud.get_tasks(db, search=search)
    responses = [_task_to_response(t, db) for t in tasks]
    return TaskListResponse(tasks=responses, total=len(responses))


@app.get("/tasks/search", response_model=List[TaskResponse])
def search_tasks(
    q: str = Query(..., min_length=1, description="Autocomplete query"),
    limit: int = Query(10, ge=1, le=50),
    db: Session = Depends(get_db),
):
    """Debounced autocomplete search endpoint."""
    tasks = crud.search_tasks(db, query=q, limit=limit)
    return [_task_to_response(t, db) for t in tasks]


@app.get("/tasks/{task_id}", response_model=TaskResponse)
def get_task(task_id: int, db: Session = Depends(get_db)):
    """Get a single task by its ID."""
    task = crud.get_task(db, task_id)
    if not task:
        raise HTTPException(status_code=404, detail="Task not found")
    return _task_to_response(task, db)


@app.post("/tasks", response_model=TaskResponse, status_code=201)
def create_task(task_data: TaskCreate, db: Session = Depends(get_db)):
    """Create a new task."""
    try:
        task = crud.create_task(db, task_data)
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))
    return _task_to_response(task, db)


@app.put("/tasks/{task_id}", response_model=TaskResponse)
def update_task(task_id: int, task_data: TaskUpdate, db: Session = Depends(get_db)):
    """Update an existing task."""
    try:
        task = crud.update_task(db, task_id, task_data)
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))
    if not task:
        raise HTTPException(status_code=404, detail="Task not found")
    return _task_to_response(task, db)


@app.delete("/tasks/{task_id}", status_code=204)
def delete_task(task_id: int, db: Session = Depends(get_db)):
    """Delete a task."""
    deleted = crud.delete_task(db, task_id)
    if not deleted:
        raise HTTPException(status_code=404, detail="Task not found")
    return None


# ─── Draft Endpoints ───

@app.get("/drafts/{client_id}", response_model=DraftData)
def get_draft(client_id: str):
    """Retrieve saved draft data for a given client."""
    data = _drafts.get(client_id, {})
    return DraftData(**data)


@app.post("/drafts/{client_id}", response_model=DraftData)
def save_draft(client_id: str, draft: DraftData):
    """Save or update draft form data."""
    _drafts[client_id] = draft.model_dump()
    return draft


@app.delete("/drafts/{client_id}", status_code=204)
def clear_draft(client_id: str):
    """Clear draft data after successful save."""
    _drafts.pop(client_id, None)
    return None
