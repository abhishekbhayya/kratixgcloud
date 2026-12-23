
output "vpc_name" {
  description = "Created VPC name"
  value       = google_compute_network.platform.name
}

output "vpc_id" {
  description = "Created VPC ID"
  value       = google_compute_network.platform.id
}

output "subnet_name" {
  description = "Created subnet name"
  value       = google_compute_subnetwork.platform.name
}

output "subnet_self_link" {
  description = "Created subnet self link"
  value       = google_compute_subnetwork.platform.self_link
}
