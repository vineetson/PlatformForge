# Optional GCP sandbox

PlatformForge runs locally on Kind. Use this guide if you choose to deploy to a separate Google Cloud sandbox.

## Plan the sandbox

Use a separate billing-enabled sandbox. Review quotas and IP ranges, and configure budget alerts before provisioning. Alerts-only budgets notify you about spending. The GKE cluster, node VMs, Cloud NAT, and storage can accrue charges. [Google Cloud budget documentation](https://docs.cloud.google.com/billing/docs/how-to/budgets)

The first cloud plan needs an explicit project ID, region, and Application Default Credentials. Once the sandbox is selected, check its billing status and enabled APIs using `gcloud billing projects describe PROJECT_ID` and `gcloud services list --enabled --project PROJECT_ID`. On Windows, the workspace Terraform binary is `.tools\terraform\terraform.exe`. If the Cloud SDK finds the Microsoft Store Python alias, set `$env:CLOUDSDK_PYTHON = (Get-Command python.exe).Source` in PowerShell before running `gcloud.cmd`.

Set `TF_VAR_project_id` and `TF_VAR_region` for the bootstrap plan. The dev stack also needs `TF_VAR_location` (for example, `asia-south1-a` for `asia-south1`) and `TF_VAR_admin_cidr` (trusted public IPv4 `/32`). The dev stack uses private nodes and an authorized public control plane endpoint. Review the bootstrap plan separately. Initialize the dev backend only after the state bucket exists.

```bash
terraform -chdir=infra/bootstrap init -lockfile=readonly
terraform -chdir=infra/bootstrap plan -out=bootstrap.plan
# After reviewing, apply the bucket plan once with
# terraform -chdir=infra/bootstrap apply bootstrap.plan
export BUCKET="$TF_VAR_project_id-tfstate"
terraform -chdir=infra/envs/dev init -lockfile=readonly -backend-config="bucket=$BUCKET" -backend-config=prefix=envs/dev/core
python generate.py
terraform -chdir=infra/envs/dev plan -var-file=../../../out/services.tfvars.json -out=dev.plan
```

Back up the local bootstrap state securely. Use the same generated variable file on every plan to retain requested storage. Check billing, region, cluster quotas, network ranges and node service account permissions before applying a saved plan. The identity root uses separate GCS prefix identity/dev and requires numeric github_owner_id and infra_repo_id as strings. It creates an infrastructure trust relationship only. Grant only approved roles separately. No automatic Terraform apply is enabled.

## Release and reconcile

Create a separate build WIF provider restricted to the approved repository and main branch. Grant its service account Artifact Registry Writer on the platformforge repository. Set GCP_PROJECT, BUILD_WIF_PROVIDER and BUILD_SA on the protected dev-release environment. Allow Actions to open PRs. Run Release payments to development from main after the registry exists. Check the image digest and rendered Helm output before merging. PRs opened with GITHUB_TOKEN may require manual checks or an installation token to trigger downstream CI. Add scanning, signatures and pinned action SHAs before production use.

Once the first digest is merged, install Argo CD on the intended sandbox cluster, give it read access to Git, and replace YOUR_ORG in both GitOps manifests. Check the kubectl context, then apply platform/namespace.yaml, gitops/project.yaml and gitops/application.yaml in that order. Use a different cluster from the Helm lab so two controllers never own the same release. Review status and revert the digest commit to roll back.
