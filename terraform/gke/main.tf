
resource "google_compute_network" "gke" {
  name                    = "${var.cluster_name}-vpc"
  auto_create_subnetworks = false
  routing_mode            = "REGIONAL"
}

resource "google_compute_subnetwork" "gke" {
  name          = "${var.cluster_name}-subnet"
  region        = var.region
  network       = google_compute_network.gke.id
  ip_cidr_range = "10.10.0.0/20"

  secondary_ip_range {
    range_name    = "gke-pods"
    ip_cidr_range = "10.20.0.0/16"
  }

  secondary_ip_range {
    range_name    = "gke-services"
    ip_cidr_range = "10.30.0.0/20"
  }
}

data "google_service_account" "gke_nodes" {
  account_id = "platform-gke-node"
  project    = var.project_id
}

resource "google_container_cluster" "gke" {
  name = var.cluster_name

  location = var.cluster_type == "regional" ? var.region : var.zone

  network    = google_compute_network.gke.id
  subnetwork = google_compute_subnetwork.gke.id

  networking_mode = "VPC_NATIVE"

  ip_allocation_policy {
    cluster_secondary_range_name  = "gke-pods"
    services_secondary_range_name = "gke-services"
  }

  remove_default_node_pool = true
  initial_node_count       = 1
  deletion_protection      = false

  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  release_channel {
    channel = "REGULAR"
  }
}

resource "google_container_node_pool" "workers" {
  name     = "${var.cluster_name}-pool"
  location = google_container_cluster.gke.location
  cluster  = google_container_cluster.gke.name

  # Zonal: node_count is the total because there is one zone.
  # Regional: use total limits so node_count remains the total across zones.
  node_count = var.cluster_type == "zonal" ? var.node_count : null

  dynamic "autoscaling" {
    for_each = var.cluster_type == "regional" ? [1] : []

    content {
      total_min_node_count = var.node_count
      total_max_node_count = var.node_count
    }
  }

  node_config {
    machine_type    = var.machine_type
    disk_size_gb    = 30
    disk_type       = "pd-standard"
    service_account = data.google_service_account.gke_nodes.email

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }
}
