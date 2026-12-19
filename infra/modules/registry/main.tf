resource "google_artifact_registry_repository" "images" {
  location      = var.region
  repository_id = "platformforge"
  format        = "DOCKER"
  description   = "Immutable application image releases"
  docker_config { immutable_tags = true }
}
resource "google_artifact_registry_repository_iam_member" "reader" {
  location   = google_artifact_registry_repository.images.location
  repository = google_artifact_registry_repository.images.name
  role       = "roles/artifactregistry.reader"
  member     = "serviceAccount:${var.node_sa}"
}
