variable "storage_services" {
  type    = set(string)
  default = []
}
resource "google_storage_bucket" "service" {
  for_each                    = var.storage_services
  name                        = "${var.project_id}-${substr(sha256(each.key), 0, 12)}-dev"
  location                    = var.region
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = false
  versioning { enabled = true }
  labels = { service = each.key, team = "payments", environment = "dev" }
  lifecycle { prevent_destroy = true }
}
