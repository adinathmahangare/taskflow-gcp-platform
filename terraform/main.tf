locals {
  required_services = toset([
    "artifactregistry.googleapis.com",
    "compute.googleapis.com",
  ])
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
