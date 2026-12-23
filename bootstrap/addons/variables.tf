
variable "project_id" {
  description = "GCP project ID"
  type        = string
  default     = "project-2ad285f5-2828-46ef-9de"
}

variable "cluster_name" {
  description = "Name of the existing platform GKE cluster"
  type        = string
  default     = "platform-gke"
}

variable "cluster_location" {
  description = "Zone where the platform GKE cluster is running"
  type        = string
  default     = "asia-south1-a"
}
