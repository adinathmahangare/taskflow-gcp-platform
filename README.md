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
- Granted the GKE node service account read access to the private image repository.
- Validated the configuration with `terraform fmt`, `terraform validate`, and `terraform plan` before applying it.

### Sprint 5: GKE deployment

- Added an opt-in, single-node zonal GKE Standard cluster to the Terraform configuration.
- Connected the cluster to the existing VPC-native GKE subnet ranges.
- Added Kubernetes manifests for the API, an internal PostgreSQL service, and a ClusterIP service.
- Used a Kubernetes Secret created locally rather than committing database credentials.
- Used `kubectl port-forward` for local testing instead of creating a billable public load balancer.

### Sprint 6: Helm packaging

- Packaged the TaskFlow API and development PostgreSQL database into a reusable Helm chart.
- Moved image, replica, service, resource, and secret settings into chart values.
- Added standard Helm labels and templates to support consistent releases.
- Used `helm lint`, `helm template`, and `helm upgrade --install` for chart validation and deployment.
- Kept database credentials external to the chart through an existing Kubernetes Secret.

### Sprint 7: CI/CD automation with GitHub Actions

- Automated the build-push-deploy flow with a GitHub Actions workflow at `.github/workflows/ci-cd.yml`.
- Added a `test` job that installs dependencies and runs the test suite before any deployment step executes.
- Added a `build-and-push` job that builds the Docker image and pushes it to Artifact Registry, tagged with both the Git SHA and `latest`.
- Added a `deploy` job that authenticates to GKE and runs `helm upgrade --install`, pinning the release to the freshly built image tag.
- Replaced long-lived service account JSON keys with Workload Identity Federation for keyless, short-lived authentication to Google Cloud.
- Gated the deploy job behind a GitHub Environment (`production`) to allow an optional manual-approval step before releasing to GKE.
- Verified the pipeline end-to-end: a push to `main` triggers tests, an image build/push, and a Helm-managed rollout without any manual `gcloud`, `docker`, or `helm` commands.

### Sprint 8: Monitoring & Observability

- Enabled Google Cloud Logging for Kubernetes workloads (`SYSTEM_COMPONENTS` and `WORKLOADS`) through Terraform.
- Collected FastAPI and PostgreSQL container logs in Google Cloud Logs Explorer.
- Built a centralized Google Cloud Monitoring dashboard for TaskFlow.
- Monitored Kubernetes node CPU and memory utilization.
- Monitored API and PostgreSQL container CPU and memory usage.
- Configured log-based monitoring for application troubleshooting.
- Created alerting policies for infrastructure resource utilization and application failures.
- Used only Google Cloud's managed Monitoring and Logging services, avoiding self-managed Prometheus or Grafana to keep the solution simple and cost-effective.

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

## Deploy to GKE

The GKE cluster is disabled by default with `enable_gke = false`. This preserves the Sprint 4
VPC and Artifact Registry without creating node costs. To create the cluster, update your local
`terraform/terraform.tfvars` file:

```hcl
enable_gke = true
```

Review and apply the cluster plan:

```powershell
cd terraform
terraform fmt -check
terraform validate
terraform plan
terraform apply
```

Configure local cluster access and Docker authentication:

```powershell
gcloud container clusters get-credentials taskflow-gke --zone asia-south1-a --project project-577cb86a-a8ac-44b1-8f0
gcloud auth configure-docker asia-south1-docker.pkg.dev
```

Build and publish the API image from the repository root:

```powershell
docker build -t asia-south1-docker.pkg.dev/project-577cb86a-a8ac-44b1-8f0/taskflow-images/taskflow-api:latest .
docker push asia-south1-docker.pkg.dev/project-577cb86a-a8ac-44b1-8f0/taskflow-images/taskflow-api:latest
```

Create the non-committed development database secret and deploy the manifests:

```powershell
kubectl apply -f kubernetes/taskflow/namespace.yaml
kubectl create secret generic taskflow-database --namespace taskflow --from-literal=POSTGRES_DB=taskflow --from-literal=POSTGRES_USER=taskflow --from-literal=POSTGRES_PASSWORD=taskflow --from-literal=DATABASE_URL='postgresql+psycopg://taskflow:taskflow@taskflow-postgres:5432/taskflow' --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -k kubernetes/taskflow
kubectl rollout status deployment/taskflow-api --namespace taskflow
```

The PostgreSQL deployment uses `emptyDir` storage and is for learning only. Its data is lost if
the PostgreSQL Pod is recreated.

Verify the deployment and access it without a public load balancer:

```powershell
kubectl get pods,services --namespace taskflow
kubectl port-forward service/taskflow-api 8080:8000 --namespace taskflow
```

Open `http://localhost:8080/docs` while port forwarding is running.

To stop GKE costs while retaining the Sprint 4 VPC and Artifact Registry, set `enable_gke = false`
in your local `terraform.tfvars`, then apply the change:

```powershell
cd terraform
terraform apply
```

## Deploy with Helm

Helm packages the TaskFlow Kubernetes resources as a versioned release. The chart does not create
database credentials; create the development secret locally before installing the release.

```powershell
kubectl create namespace taskflow --dry-run=client -o yaml | kubectl apply -f -
kubectl create secret generic taskflow-database --namespace taskflow --from-literal=POSTGRES_DB=taskflow --from-literal=POSTGRES_USER=taskflow --from-literal=POSTGRES_PASSWORD=taskflow --from-literal=DATABASE_URL='postgresql+psycopg://taskflow:taskflow@taskflow-postgres:5432/taskflow' --dry-run=client -o yaml | kubectl apply -f -
```

Validate the chart locally before installing it:

```powershell
helm lint helm/taskflow
helm template taskflow helm/taskflow --namespace taskflow -f helm/taskflow/values-dev.yaml
```

Install or upgrade the TaskFlow Helm release:

```powershell
helm upgrade --install taskflow helm/taskflow --namespace taskflow --create-namespace -f helm/taskflow/values-dev.yaml --wait
```

Inspect release history or roll back to the first revision when testing upgrades:

```powershell
helm list --namespace taskflow
helm history taskflow --namespace taskflow
helm rollback taskflow 1 --namespace taskflow
```

## Example task

Send this JSON body to `POST /tasks` in Swagger:

```json
{
  "title": "Create the TaskFlow API",
  "description": "Complete Sprint 2"
}
```

## Automated deployment with GitHub Actions

[#automated-deployment-with-github-actions](#automated-deployment-with-github-actions)

Every push to `main` runs the full pipeline: test → build & push the image to Artifact Registry → deploy to GKE with Helm. The workflow lives at `.github/workflows/ci-cd.yml`.

### One-time setup

Create a dedicated service account for CI/CD and grant it the minimum roles needed:

```
gcloud iam service-accounts create github-actions-ci \
  --project=PROJECT_ID \
  --display-name="GitHub Actions CI/CD"

gcloud projects add-iam-policy-binding PROJECT_ID \
  --member="serviceAccount:github-actions-ci@PROJECT_ID.iam.gserviceaccount.com" \
  --role="roles/artifactregistry.writer"

gcloud projects add-iam-policy-binding PROJECT_ID \
  --member="serviceAccount:github-actions-ci@PROJECT_ID.iam.gserviceaccount.com" \
  --role="roles/container.developer"
```

Configure Workload Identity Federation so GitHub Actions can authenticate without a downloadable key:

```
gcloud iam workload-identity-pools create "github-pool" \
  --project=PROJECT_ID --location="global"

gcloud iam workload-identity-pools providers create-oidc "github-provider" \
  --project=PROJECT_ID --location="global" \
  --workload-identity-pool="github-pool" \
  --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository" \
  --attribute-condition="assertion.repository=='adinathmahangare/taskflow-gcp-platform'" \
  --issuer-uri="https://token.actions.githubusercontent.com"

gcloud iam service-accounts add-iam-policy-binding \
  "github-actions-ci@PROJECT_ID.iam.gserviceaccount.com" \
  --role="roles/iam.workloadIdentityUser" \
  --member="principalSet://iam.googleapis.com/projects/PROJECT_NUMBER/locations/global/workloadIdentityPools/github-pool/attribute.repository/adinathmahangare/taskflow-gcp-platform"
```

Add these repository secrets under **Settings → Secrets and variables → Actions**:

| Secret | Value |
| --- | --- |
| `GCP_PROJECT_ID` | Google Cloud project ID |
| `WIF_PROVIDER` | Full Workload Identity provider resource name |
| `WIF_SERVICE_ACCOUNT` | `github-actions-ci@PROJECT_ID.iam.gserviceaccount.com` |

### Triggering a deployment

```
git push origin main
```

Or trigger manually from the **Actions** tab using the `workflow_dispatch` event. Progress and logs are visible under **Actions → CI-CD Pipeline**.

The pipeline assumes the GKE cluster (`enable_gke = true`) and the `taskflow-database` Secret already exist, matching the manual setup described in [Deploy to GKE](#deploy-to-gke) and [Deploy with Helm](#deploy-with-helm).


## Monitoring & Observability

TaskFlow uses Google Cloud's native Monitoring and Logging services to observe
application health without deploying additional monitoring infrastructure.

### Features

- Google Cloud Logging for Kubernetes workloads
- Google Cloud Monitoring dashboards
- Infrastructure and application metrics
- Email alert notifications
- Log-based troubleshooting
- Managed Prometheus enabled for future application metrics

### Dashboard

The TaskFlow Monitoring Dashboard contains:

- Node CPU Utilization
- Node Memory Utilization
- API Container CPU Utilization
- API Container Memory Usage
- PostgreSQL CPU Utilization
- PostgreSQL Memory Usage
- Pod Ready Latency
- Network Traffic

The dashboard provides a real-time overview of both the Kubernetes cluster and
the running TaskFlow application.

### Alert Policies

The following alert policies are configured:

| Alert | Purpose |
| ------ | ------- |
| High Node CPU | Node CPU utilization exceeds 80% for 5 minutes |
| High Node Memory | Node memory utilization exceeds 80% for 5 minutes |
| API High CPU | FastAPI container CPU request utilization exceeds 80% |
| API High Memory | FastAPI container memory usage exceeds the configured threshold |
| CrashLoopBackOff | Sends an alert when Kubernetes reports CrashLoopBackOff or container restart failures |

Alerts use Google Cloud Monitoring notification channels and send email
notifications whenever a policy is triggered.

### View Application Logs

Application logs can be viewed in **Logs Explorer** using:

```
resource.type="k8s_container"
resource.labels.cluster_name="taskflow-gke"
resource.labels.namespace_name="taskflow"
```

This displays FastAPI application logs, PostgreSQL logs, Kubernetes events,
and health check requests.

### Cost Optimization

To minimize Google Cloud costs:

- GKE can be disabled by setting `enable_gke = false` in `terraform.tfvars`.
- Monitoring dashboards and alert policies remain available and automatically
  resume collecting data after the cluster is recreated.
- Artifact Registry, VPC resources, and Terraform configuration remain intact.

This allows infrastructure costs to remain low while preserving the monitoring
configuration.



