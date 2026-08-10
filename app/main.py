from typing import Annotated

from fastapi import Depends, FastAPI, HTTPException, Response, status
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Task
from app.schemas import TaskCreate, TaskRead, TaskUpdate
from prometheus_fastapi_instrumentator import Instrumentator

app = FastAPI(
    title="TaskFlow API",
    description="API for managing TaskFlow tasks.",
    version="0.2.0",
)

Instrumentator().instrument(app).expose(
    app,
    include_in_schema=False,
)

DatabaseSession = Annotated[Session, Depends(get_db)]


@app.get("/")
def read_root() -> dict[str, str]:
    return {"message": "TaskFlow API is running"}


@app.get("/health")
def health_check(database_session: DatabaseSession) -> dict[str, str]:
    try:
        database_session.execute(text("SELECT 1"))
    except SQLAlchemyError as error:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Database is unavailable",
        ) from error

    return {"status": "healthy"}


@app.post("/tasks", response_model=TaskRead, status_code=status.HTTP_201_CREATED)
def create_task(task_data: TaskCreate, database_session: DatabaseSession) -> Task:
    task = Task(**task_data.model_dump())
    database_session.add(task)
    database_session.commit()
    database_session.refresh(task)
    return task


@app.get("/tasks", response_model=list[TaskRead])
def list_tasks(database_session: DatabaseSession) -> list[Task]:
    return list(database_session.query(Task).order_by(Task.id).all())


@app.get("/tasks/{task_id}", response_model=TaskRead)
def get_task(task_id: int, database_session: DatabaseSession) -> Task:
    return find_task(task_id, database_session)


@app.patch("/tasks/{task_id}", response_model=TaskRead)
def update_task(
    task_id: int, task_data: TaskUpdate, database_session: DatabaseSession
) -> Task:
    task = find_task(task_id, database_session)

    for field_name, value in task_data.model_dump(exclude_unset=True).items():
        setattr(task, field_name, value)

    database_session.commit()
    database_session.refresh(task)
    return task


@app.delete("/tasks/{task_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_task(task_id: int, database_session: DatabaseSession) -> Response:
    task = find_task(task_id, database_session)
    database_session.delete(task)
    database_session.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


def find_task(task_id: int, database_session: Session) -> Task:
    task = database_session.get(Task, task_id)
    if task is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Task not found",
        )
    return task
