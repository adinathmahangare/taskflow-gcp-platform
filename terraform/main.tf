locals {
  required_services = toset([
    "artifactregistry.googleapis.com",
    "container.googleapis.com",
    "compute.googleapis.com",
    "logging.googleapis.com",
    "monitoring.googleapis.com",
  ])
}

data "google_project" "taskflow" {
  project_id = var.project_id
}

resource "google_project_service" "required" {
  for_each = local.required_services

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

resource "google_compute_network" "taskflow" {
  name                    = var.network_name
  auto_create_subnetworks = false
  routing_mode            = "GLOBAL"

  depends_on = [google_project_service.required]
}

resource "google_compute_subnetwork" "taskflow" {
  name                     = "${var.network_name}-${var.region}"
  ip_cidr_range            = var.subnet_cidr_range
  network                  = google_compute_network.taskflow.id
  private_ip_google_access = true
  region                   = var.region

  secondary_ip_range {
    range_name    = "gke-pods"
    ip_cidr_range = var.gke_pods_cidr_range
  }

  secondary_ip_range {
    range_name    = "gke-services"
    ip_cidr_range = var.gke_services_cidr_range
  }
}

resource "google_artifact_registry_repository" "taskflow" {
  location      = var.region
  repository_id = var.repository_id
  description   = "Docker images for the TaskFlow platform."
  format        = "DOCKER"

  depends_on = [google_project_service.required]
}

resource "google_artifact_registry_repository_iam_member" "gke_nodes" {
  location   = google_artifact_registry_repository.taskflow.location
  repository = google_artifact_registry_repository.taskflow.name
  role       = "roles/artifactregistry.reader"
  member     = "serviceAccount:${data.google_project.taskflow.number}-compute@developer.gserviceaccount.com"
  project    = var.project_id

  depends_on = [google_artifact_registry_repository.taskflow]
}

resource "google_container_cluster" "taskflow" {
  count = var.enable_gke ? 1 : 0

  name                     = var.cluster_name
  location                 = var.zone
  network                  = google_compute_network.taskflow.id
  subnetwork               = google_compute_subnetwork.taskflow.id
  remove_default_node_pool = true
  initial_node_count       = 1
  deletion_protection      = false

  networking_mode = "VPC_NATIVE"

  ip_allocation_policy {
    cluster_secondary_range_name  = "gke-pods"
    services_secondary_range_name = "gke-services"
  }

  release_channel {
    channel = "REGULAR"
  }

  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  logging_config {
    enable_components = [
      "SYSTEM_COMPONENTS",
      "WORKLOADS"
    ]
  }

  monitoring_config {
    enable_components = [
      "SYSTEM_COMPONENTS",
      "WORKLOADS"
    ]
  }

  depends_on = [google_project_service.required]
}

resource "google_container_node_pool" "taskflow" {
  count = var.enable_gke ? 1 : 0

  name       = "taskflow-pool"
  cluster    = google_container_cluster.taskflow[0].name
  location   = var.zone
  node_count = 1

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  node_config {
    machine_type = var.node_machine_type
    oauth_scopes = ["https://www.googleapis.com/auth/cloud-platform"]
    tags         = ["taskflow-gke-node"]
  }
}
