
data "kubectl_file_documents" "kratix_installer" {
  content = file("${path.module}/kratix-installer.yaml")
}

# 1. Create the installer's identity
resource "kubectl_manifest" "installer_service_account" {
  yaml_body = data.kubectl_file_documents.kratix_installer.documents[1]
}

# 2. Define the installer's permissions
resource "kubectl_manifest" "installer_cluster_role" {
  yaml_body = data.kubectl_file_documents.kratix_installer.documents[2]
}

# 3. Grant those permissions to the ServiceAccount
resource "kubectl_manifest" "installer_cluster_role_binding" {
  yaml_body = data.kubectl_file_documents.kratix_installer.documents[3]

  depends_on = [
    kubectl_manifest.installer_service_account,
    kubectl_manifest.installer_cluster_role
  ]
}

# 4. Start the installer Job
resource "kubectl_manifest" "installer_job" {
  yaml_body = data.kubectl_file_documents.kratix_installer.documents[0]

  depends_on = [
    kubectl_manifest.installer_cluster_role_binding
  ]
}
