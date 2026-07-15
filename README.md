# TaskFlow GCP Platform

TaskFlow is a FastAPI application built incrementally to demonstrate platform-engineering practices on Google Cloud.

## Milestones

### Sprint 1: API foundation

- Created the FastAPI application entry point.
- Added `GET /`, which returns `{"message": "TaskFlow API is running"}`.
- Added `GET /health` as the service health endpoint.
- Verified the application locally with Uvicorn.
- Used FastAPI's generated Swagger UI at `http://localhost:8000/docs`.

## Prerequisites

- Python 3.12 or later
- PostgreSQL 16 or later

## Local setup

Create and activate a virtual environment, then install the locked dependencies:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

Create a local PostgreSQL role and database:

```powershell
psql -U postgres -c "CREATE USER taskflow WITH PASSWORD 'taskflow';"
createdb -U postgres -O taskflow taskflow
```

Set the database connection string for the current PowerShell session:

```powershell
$env:DATABASE_URL = "postgresql+psycopg://taskflow:taskflow@localhost:5432/taskflow"
```

The default connection string is listed in `.env.example`. Do not commit a real `.env` file or credentials.

Apply the database schema, then run the API:

```powershell
alembic upgrade head
uvicorn app.main:app --reload
```

## API endpoints

| Method | Path | Purpose |
| --- | --- | --- |
| `GET` | `/` | Service identity response |
| `GET` | `/health` | Verifies the API and PostgreSQL connection |
| `POST` | `/tasks` | Creates a task |
| `GET` | `/tasks` | Lists all tasks |
| `GET` | `/tasks/{task_id}` | Retrieves one task |
| `PATCH` | `/tasks/{task_id}` | Updates a task |
| `DELETE` | `/tasks/{task_id}` | Deletes a task |

Interactive API documentation is available at `http://localhost:8000/docs`.

## Example task

Send this JSON body to `POST /tasks` in Swagger:

```json
{
  "title": "Create the TaskFlow API",
  "description": "Complete Sprint 2"
}
```
