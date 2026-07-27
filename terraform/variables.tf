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

variable "enable_gke" {
  type        = bool
  description = "Creates the GKE cluster when true. Keep false to retain only low-cost Sprint 4 infrastructure."
  default     = false
}

variable "cluster_name" {
  type        = string
  description = "Name of the zonal GKE cluster."
  default     = "taskflow-gke"
}

variable "zone" {
  type        = string
  description = "Google Cloud zone for the cost-conscious zonal GKE cluster."
  default     = "asia-south1-a"
}

variable "node_machine_type" {
  type        = string
  description = "Machine type for the single GKE node."
  default     = "e2-medium"
}
