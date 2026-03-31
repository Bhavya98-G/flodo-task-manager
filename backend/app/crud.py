"""CRUD operations for tasks."""
from typing import List, Optional
from sqlalchemy.orm import Session
from sqlalchemy import or_

from .models import Task, TaskStatus
from .schemas import TaskCreate, TaskUpdate


def get_tasks(db: Session, search: Optional[str] = None) -> List[Task]:
    """Get all tasks, optionally filtered by search query."""
    query = db.query(Task)
    if search:
        search_term = f"%{search}%"
        query = query.filter(
            or_(
                Task.title.ilike(search_term),
                Task.description.ilike(search_term),
            )
        )
    return query.order_by(Task.created_at.desc()).all()


def get_task(db: Session, task_id: int) -> Optional[Task]:
    """Get a single task by ID."""
    return db.query(Task).filter(Task.id == task_id).first()


def create_task(db: Session, task_data: TaskCreate) -> Task:
    """Create a new task."""
    # Validate blocked_by_id exists if provided
    if task_data.blocked_by_id is not None:
        blocker = db.query(Task).filter(Task.id == task_data.blocked_by_id).first()
        if not blocker:
            raise ValueError(f"Blocking task with id {task_data.blocked_by_id} not found")

    db_task = Task(
        title=task_data.title,
        description=task_data.description,
        status=task_data.status,
        priority=task_data.priority,
        blocked_by_id=task_data.blocked_by_id,
    )
    db.add(db_task)
    db.commit()
    db.refresh(db_task)
    return db_task


def update_task(db: Session, task_id: int, task_data: TaskUpdate) -> Optional[Task]:
    """Update an existing task."""
    db_task = db.query(Task).filter(Task.id == task_id).first()
    if not db_task:
        return None

    update_dict = task_data.model_dump(exclude_unset=True)

    # Validate blocked_by_id if being updated
    if "blocked_by_id" in update_dict and update_dict["blocked_by_id"] is not None:
        if update_dict["blocked_by_id"] == task_id:
            raise ValueError("A task cannot block itself")
        blocker = db.query(Task).filter(Task.id == update_dict["blocked_by_id"]).first()
        if not blocker:
            raise ValueError(f"Blocking task with id {update_dict['blocked_by_id']} not found")

    for key, value in update_dict.items():
        setattr(db_task, key, value)

    db.commit()
    db.refresh(db_task)
    return db_task


def delete_task(db: Session, task_id: int) -> bool:
    """Delete a task by ID. Also clears blocked_by_id references."""
    db_task = db.query(Task).filter(Task.id == task_id).first()
    if not db_task:
        return False

    # Clear references from tasks blocked by this one
    db.query(Task).filter(Task.blocked_by_id == task_id).update(
        {"blocked_by_id": None}, synchronize_session="fetch"
    )

    db.delete(db_task)
    db.commit()
    return True


def search_tasks(db: Session, query: str, limit: int = 10) -> List[Task]:
    """Search tasks by title for autocomplete. Used by debounced search."""
    search_term = f"%{query}%"
    return (
        db.query(Task)
        .filter(Task.title.ilike(search_term))
        .limit(limit)
        .all()
    )
