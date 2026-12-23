variable "project_id" {
  description = "GCP project ID where the GKE cluster will be created"
  type        = string
}

variable "cluster_name" {
  description = "Name of the GKE cluster"
  type        = string
}

variable "cluster_type" {
  description = "GKE cluster availability type"
  type        = string
  default     = "zonal"

  validation {
    condition     = contains(["zonal", "regional"], var.cluster_type)
    error_message = "cluster_type must be either zonal or regional."
  }
}

variable "region" {
  description = "GCP region for the GKE cluster"
  type        = string
  default     = "asia-south1"
}

variable "zone" {
  description = "GCP zone used when cluster_type is zonal"
  type        = string
  default     = "asia-south1-a"
}

variable "machine_type" {
  description = "Machine type for GKE worker nodes"
  type        = string
  default     = "e2-standard-2"
}

variable "node_count" {
  description = "Number of worker nodes"
  type        = number
  default     = 1
}