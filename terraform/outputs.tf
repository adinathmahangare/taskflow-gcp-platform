output "artifact_registry_repository" {
  description = "Artifact Registry repository resource name."
  value       = google_artifact_registry_repository.taskflow.name
}

output "artifact_registry_docker_url" {
  description = "Docker image repository URL for TaskFlow images."
  value = format(
    "%s-docker.pkg.dev/%s/%s",
    var.region,
    var.project_id,
    google_artifact_registry_repository.taskflow.repository_id,
  )
}

output "vpc_name" {
  description = "Name of the TaskFlow VPC network."
  value       = google_compute_network.taskflow.name
}

output "subnet_name" {
  description = "Name of the TaskFlow subnet."
  value       = google_compute_subnetwork.taskflow.name
}

output "gke_cluster_name" {
  description = "GKE cluster name when enable_gke is true."
  value       = try(google_container_cluster.taskflow[0].name, null)
}

output "gke_cluster_zone" {
  description = "GKE cluster zone when enable_gke is true."
  value       = var.enable_gke ? var.zone : null
}
