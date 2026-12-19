resource "google_iam_workload_identity_pool" "github" {
  workload_identity_pool_id = "pf-infra-apply"
}
resource "google_iam_workload_identity_pool_provider" "apply" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "github"
  oidc { issuer_uri = "https://token.actions.githubusercontent.com" }
  attribute_mapping = {
    "google.subject"          = "assertion.sub"
    "attribute.repository_id" = "assertion.repository_id"
    "attribute.owner_id"      = "assertion.repository_owner_id"
  }
  attribute_condition = "assertion.repository_owner_id == '${var.github_owner_id}' && assertion.repository_id == '${var.infra_repo_id}' && assertion.ref == 'refs/heads/main'"
}
resource "google_service_account" "apply" {
  account_id = "pf-infra-apply"
}
resource "google_service_account_iam_member" "apply_wif" {
  service_account_id = google_service_account.apply.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository_id/${var.infra_repo_id}"
}
output "apply_provider" {
  value = google_iam_workload_identity_pool_provider.apply.name
}
output "apply_sa" { value = google_service_account.apply.email }
