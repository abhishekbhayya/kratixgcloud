
variable "project_id" {
  description = "GCP project ID"
  type        = string
  default     = "project-2ad285f5-2828-46ef-9de"
}

variable "region" {
  description = "GCP region"
  type        = string
  default     = "asia-south1"
}

variable "network_name" {
  description = "Name of the custom VPC"
  type        = string
  default     = "platform-vpc"
}

variable "subnet_name" {
  description = "Name of the GKE subnet"
  type        = string
  default     = "platform-subnet"
}
