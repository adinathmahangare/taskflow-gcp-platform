# TaskFlow GCP Platform

TaskFlow is a FastAPI application built incrementally to demonstrate platform-engineering practices on Google Cloud.

## Milestones

### Sprint 1: API foundation

- Created the FastAPI application entry point.
- Added `GET /`, which returns `{"message": "TaskFlow API is running"}`.
- Added `GET /health` as the service health endpoint.
- Verified the application locally with Uvicorn.
- Used FastAPI's generated Swagger UI at `http://localhost:8000/docs`.

### Sprint 2: PostgreSQL task management

- Added PostgreSQL persistence with SQLAlchemy.
- Created and applied an Alembic migration for the `tasks` table.
- Implemented create, list, retrieve, update, and delete task endpoints.
- Updated `GET /health` to verify database connectivity.

![Sprint 2 Swagger UI](screenshots/sprint-2/swagger-crud-api.png)

### Sprint 3: Containerized local environment

- Packaged the API with Docker.
- Added Docker Compose to run the API and PostgreSQL together.
- Added database and API health checks.
- Applied Alembic migrations automatically when the API container starts.
- Verified the API and PostgreSQL containers run successfully together.

![Sprint 3 Docker Compose running](screenshots/sprint-3/docker-compose-running.png)

### Sprint 4: Infrastructure as code

- Provisioned Google Cloud infrastructure with Terraform in `asia-south1`.
- Created the `taskflow-vpc` custom VPC and regional subnet.
- Reserved secondary IP ranges for the future GKE cluster's Pods and Services.
- Created the `taskflow-images` private Docker Artifact Registry repository.
- Enabled the required Compute Engine and Artifact Registry APIs.
- Validated the configuration with `terraform fmt`, `terraform validate`, and `terraform plan` before applying it.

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

## Run with Docker

Docker Compose starts the API and an isolated PostgreSQL container. It does not use the
locally installed PostgreSQL database.

```powershell
docker compose up --build
```

After both services are healthy, open `http://localhost:8000/docs`.

Use these commands to inspect or stop the local container environment:

```powershell
docker compose ps
docker compose logs -f
docker compose down
```

To remove the Docker PostgreSQL data volume and start with an empty database, run:

```powershell
docker compose down -v
```

## Provision Google Cloud infrastructure

Terraform provisions the TaskFlow VPC, GKE-ready subnet ranges, and Artifact Registry.
Review the plan before applying it because `terraform apply` creates Google Cloud resources.

```powershell
cd terraform
Copy-Item terraform.tfvars.example terraform.tfvars
terraform init
terraform fmt -check
terraform validate
terraform plan
```

Apply the reviewed plan:

```powershell
terraform apply
```

The resulting `artifact_registry_docker_url` output is used in a later sprint to push the
TaskFlow container image. Terraform state remains local for this learning project and is
ignored by Git. Before finishing the project or if you want to remove the created resources,
run:

```powershell
terraform destroy
```

After provisioning, verify that the deployed state matches the configuration:

```powershell
terraform plan
terraform output
```

The Artifact Registry output follows this pattern:

```text
REGION-docker.pkg.dev/PROJECT_ID/taskflow-images
```

Commit Terraform source files and `terraform/.terraform.lock.hcl`. Never commit local
`terraform.tfvars`, Terraform state files, or credentials.

## Example task

Send this JSON body to `POST /tasks` in Swagger:

```json
{
  "title": "Create the TaskFlow API",
  "description": "Complete Sprint 2"
}
```
