
resource "kubernetes_service_account_v1" "gke_provisioner_wi" {
  automount_service_account_token = true

  metadata {
    name      = "gke-provisioner-wi"
    namespace = "default"

    annotations = {
      "iam.gke.io/gcp-service-account" = "gke-provisioner@project-2ad285f5-2828-46ef-9de.iam.gserviceaccount.com"
    }
  }
}
