
output "gke_cluster_name" {
  description = "Name of the GKE cluster where Kratix is installed"
  value       = data.google_container_cluster.platform.name
}

output "gke_cluster_endpoint" {
  description = "Kubernetes API endpoint of the platform cluster"
  value       = data.google_container_cluster.platform.endpoint
  sensitive   = true
}

output "kratix_installer_job" {
  description = "Name of the Kratix Quick Start installer Job"
  value       = kubectl_manifest.installer_job.name
}
