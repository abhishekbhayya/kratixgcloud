
resource "google_service_account" "gke_node" {
  account_id   = "platform-gke-node"
  display_name = "Platform GKE Node Service Account"
}

resource "google_project_iam_member" "gke_node" {
  project = var.project_id
  role    = "roles/container.defaultNodeServiceAccount"
  member  = "serviceAccount:${google_service_account.gke_node.email}"
}

resource "google_container_cluster" "platform" {
  name     = "platform-gke"
  location = "asia-south1-a"

  network    = google_compute_network.platform.id
  subnetwork = google_compute_subnetwork.platform.id

  networking_mode = "VPC_NATIVE"

  ip_allocation_policy {
    cluster_secondary_range_name  = "gke-pods"
    services_secondary_range_name = "gke-services"
  }

  remove_default_node_pool = true
  initial_node_count       = 1

  deletion_protection = false

  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  release_channel {
    channel = "REGULAR"
  }

  depends_on = [
    google_project_service.container
  ]
}

resource "google_container_node_pool" "platform" {
  name     = "platform-pool"
  location = google_container_cluster.platform.location
  cluster  = google_container_cluster.platform.name

  node_count = 1

  node_config {
    machine_type    = "e2-standard-2"
    disk_size_gb    = 50
    disk_type       = "pd-standard"
    service_account = google_service_account.gke_node.email

    labels = {
      node-role = "platform"
    }

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  depends_on = [
    google_project_iam_member.gke_node
  ]
}

resource "google_container_node_pool" "worker" {
  name     = "worker-pool"
  location = google_container_cluster.platform.location
  cluster  = google_container_cluster.platform.name

  node_count = 1

  node_config {
    machine_type    = "e2-standard-2"
    disk_size_gb    = 50
    disk_type       = "pd-standard"
    service_account = google_service_account.gke_node.email

    labels = {
      node-role = "worker"
    }

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  depends_on = [
    google_project_iam_member.gke_node
  ]
}

output "gke_cluster_name" {
  value = google_container_cluster.platform.name
}

output "gke_cluster_location" {
  value = google_container_cluster.platform.location
}

resource "google_project_iam_member" "gke_node_artifact_registry_reader" {
  project = var.project_id
  role    = "roles/artifactregistry.reader"
  member  = "serviceAccount:${google_service_account.gke_node.email}"
}