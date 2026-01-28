terraform {
  required_version = ">= 1.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
    }
  }
}

data "google_client_config" "default" {}

data "google_container_cluster" "primary" {
  name     = google_container_cluster.primary.name
  location = var.zone
  depends_on = [google_container_node_pool.general]
}

provider "google" {
  project = var.project_id
  region  = var.region
}