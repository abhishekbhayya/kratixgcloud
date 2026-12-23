
provider "google" {
  project = var.project_id
  zone    = var.cluster_location
}


data "google_container_cluster" "platform" {
  name     = var.cluster_name
  location = var.cluster_location
}

provider "kubernetes" {
  host = "https://${data.google_container_cluster.platform.endpoint}"

  cluster_ca_certificate = base64decode(
    data.google_container_cluster.platform.master_auth[0].cluster_ca_certificate
  )

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "gke-gcloud-auth-plugin"
  }
}

provider "helm" {
  kubernetes = {
    host = "https://${data.google_container_cluster.platform.endpoint}"

    cluster_ca_certificate = base64decode(
      data.google_container_cluster.platform.master_auth[0].cluster_ca_certificate
    )

    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "gke-gcloud-auth-plugin"
    }
  }
}

provider "kubectl" {
  host = "https://${data.google_container_cluster.platform.endpoint}"

  cluster_ca_certificate = base64decode(
    data.google_container_cluster.platform.master_auth[0].cluster_ca_certificate
  )

  load_config_file = false

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "gke-gcloud-auth-plugin"
  }
}
