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
variable "github_owner_id" {
  type     = string
  nullable = false
  validation {
    condition     = can(regex("^[0-9]+$", var.github_owner_id))
    error_message = "Supply the numeric GitHub owner ID as a string."
  }
}
variable "infra_repo_id" {
  type     = string
  nullable = false
  validation {
    condition     = can(regex("^[0-9]+$", var.infra_repo_id))
    error_message = "Supply the numeric GitHub repository ID as a string."
  }
}
