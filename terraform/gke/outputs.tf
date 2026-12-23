output "cluster_name" {
  description = "Name of the GKE cluster"
  value       = google_container_cluster.gke.name
}

output "cluster_location" {
  description = "Zone where the GKE cluster is deployed"
  value       = google_container_cluster.gke.location
}

output "cluster_endpoint" {
  description = "GKE Kubernetes API endpoint"
  value       = google_container_cluster.gke.endpoint
  sensitive   = true
}

output "vpc_name" {
  description = "Name of the cluster VPC"
  value       = google_compute_network.gke.name
}

output "subnet_name" {
  description = "Name of the cluster subnet"
  value       = google_compute_subnetwork.gke.name
}

output "node_pool_name" {
  description = "Name of the GKE worker node pool"
  value       = google_container_node_pool.workers.name
}