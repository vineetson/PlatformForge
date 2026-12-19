# modules/gke/main.tf; declare string inputs below
resource "google_service_account" "node" {
  account_id   = "${var.name}-nodes"
  display_name = "GKE node identity"
}
resource "google_project_iam_member" "node_role" {
  project = var.project_id
  role    = "roles/container.defaultNodeServiceAccount"
  member  = "serviceAccount:${google_service_account.node.email}"
}
resource "google_container_cluster" "gke" {
  name                     = var.name
  location                 = var.location
  network                  = var.network
  subnetwork               = var.subnet
  initial_node_count       = 1
  remove_default_node_pool = true
  deletion_protection      = true
  networking_mode          = "VPC_NATIVE"
  ip_allocation_policy {
    cluster_secondary_range_name  = "pods"
    services_secondary_range_name = "services"
  }
  release_channel { channel = "REGULAR" }
  private_cluster_config {
    enable_private_nodes    = true
    enable_private_endpoint = var.private_endpoint
    master_ipv4_cidr_block  = "172.16.0.0/28"
  }
  master_authorized_networks_config {
    cidr_blocks {
      cidr_block   = var.admin_cidr
      display_name = "trusted-admin"
    }
  }
  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }
  datapath_provider = "ADVANCED_DATAPATH"
  node_config {
    service_account = google_service_account.node.email
    oauth_scopes    = ["https://www.googleapis.com/auth/cloud-platform"]
  }
  depends_on = [google_project_iam_member.node_role]
}
resource "google_container_node_pool" "general" {
  name     = "general"
  location = var.location
  cluster  = google_container_cluster.gke.name
  autoscaling {
    min_node_count = 1
    max_node_count = 3
  }
  management {
    auto_repair  = true
    auto_upgrade = true
  }
  node_config {
    machine_type    = "e2-standard-4"
    service_account = google_service_account.node.email
    oauth_scopes    = ["https://www.googleapis.com/auth/cloud-platform"]
    workload_metadata_config { mode = "GKE_METADATA" }
    shielded_instance_config {
      enable_secure_boot = true
    }
  }
  depends_on = [google_project_iam_member.node_role]
}
output "name" { value = google_container_cluster.gke.name }
output "node_sa" { value = google_service_account.node.email }
