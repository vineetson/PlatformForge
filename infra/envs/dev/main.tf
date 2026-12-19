terraform {
  backend "gcs" {}
  required_version = ">= 1.8, < 2.0"
  required_providers {
    google = { source = "hashicorp/google", version = "~> 6.0" }
  }
}
variable "project_id" { type = string }
variable "region" { type = string }
provider "google" {
  project = var.project_id
  region  = var.region
}
variable "location" { type = string }
variable "admin_cidr" {
  type = string
  validation {
    condition     = can(cidrnetmask(var.admin_cidr)) && endswith(var.admin_cidr, "/32")
    error_message = "Supply a trusted admin IPv4 /32."
  }
}
module "network" {
  source     = "../../modules/network"
  name       = "pf-dev"
  project_id = var.project_id
  region     = var.region
}
module "gke" {
  source           = "../../modules/gke"
  name             = "pf-dev"
  project_id       = var.project_id
  location         = var.location
  network          = module.network.network
  subnet           = module.network.subnet
  admin_cidr       = var.admin_cidr
  private_endpoint = false # sandbox only, restricted admin CIDR
}
module "registry" {
  source  = "../../modules/registry"
  region  = var.region
  node_sa = module.gke.node_sa
}
