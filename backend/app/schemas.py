"""Pydantic schemas for request/response validation."""
from datetime import datetime
from typing import Optional, List
from pydantic import BaseModel, Field


class TaskBase(BaseModel):
    """Base schema shared by create and update."""
    title: str = Field(..., min_length=1, max_length=255, description="Task title")
    description: Optional[str] = Field(None, description="Task description")
    status: str = Field("Todo", description="Task status: Todo, In Progress, Done")
    priority: str = Field("Medium", description="Priority: Low, Medium, High")
    blocked_by_id: Optional[int] = Field(None, description="ID of the blocking task")


class TaskCreate(TaskBase):
    """Schema for creating a new task."""
    pass


class TaskUpdate(BaseModel):
    """Schema for updating an existing task. All fields optional."""
    title: Optional[str] = Field(None, min_length=1, max_length=255)
    description: Optional[str] = None
    status: Optional[str] = None
    priority: Optional[str] = None
    blocked_by_id: Optional[int] = None


class TaskResponse(TaskBase):
    """Schema returned to the client."""
    id: int
    created_at: datetime
    updated_at: datetime
    is_blocked: bool = Field(False, description="Whether this task is currently blocked")

    class Config:
        from_attributes = True


class TaskListResponse(BaseModel):
    """Wrapper for paginated task lists."""
    tasks: List[TaskResponse]
    total: int


class DraftData(BaseModel):
    """Schema for saving/restoring draft form data."""
    title: Optional[str] = ""
    description: Optional[str] = ""
    priority: Optional[str] = "Medium"
    blocked_by_id: Optional[int] = None
