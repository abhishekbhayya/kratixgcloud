
terraform {
  required_version = ">= 1.6.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0"
    }


    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.0"
    }


    kubectl = {
      source  = "gavinbunney/kubectl"
      version = "~> 1.19"
    }

    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }

    http = {
      source  = "hashicorp/http"
      version = "~> 3.0"
    }
  }
}
