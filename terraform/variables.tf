variable "project_id" {
  type        = string
  description = "Google Cloud project ID where TaskFlow infrastructure is created."
}

variable "region" {
  type        = string
  description = "Google Cloud region for regional resources."
  default     = "asia-south1"
}

variable "network_name" {
  type        = string
  description = "Name of the custom VPC network."
  default     = "taskflow-vpc"
}

variable "subnet_cidr_range" {
  type        = string
  description = "Primary CIDR range for the TaskFlow subnet."
  default     = "10.10.0.0/20"
}

variable "gke_pods_cidr_range" {
  type        = string
  description = "Secondary CIDR range reserved for GKE Pods in Sprint 5."
  default     = "10.20.0.0/16"
}

variable "gke_services_cidr_range" {
  type        = string
  description = "Secondary CIDR range reserved for GKE Services in Sprint 5."
  default     = "10.30.0.0/20"
}

variable "repository_id" {
  type        = string
  description = "Artifact Registry Docker repository name."
  default     = "taskflow-images"
}
