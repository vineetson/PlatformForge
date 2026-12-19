# PlatformForge progress

## Phase 1 · Local platform

**Phase 1 passed on 2026-12-19.** The `platformforge` Kind cluster has two Ready Kubernetes v1.32.2 nodes. Helm revision 2 serves payments in `pf-payments-dev`.

### Workstation inventory · 2026-12-18

| Tool | Observed | Phase 1 decision |
| --- | --- | --- |
| Windows and shells | Windows x64 build 26300, PowerShell 5.1, Git for Windows 2.53.0 | Use the local Python interpreter and Git Bash for the existing Bash lab entry point. |
| WSL | Ubuntu listed as WSL2 and stopped. A launch reported WSL was unavailable. | Use the native Windows CLIs from Git Bash. Docker still needs a working Linux engine. |
| Python | 3.12.1, with 3.11 also installed | Installed `requirements-dev.txt` into `.venv` using 3.12.1. `pip check` passed. |
| Docker | Docker Desktop 4.103.0, Engine 29.10.2 | Installed with WinGet. The `desktop-linux` engine responded and reports Linux/amd64. |
| Kind, kubectl, Helm | Kind and Helm absent at baseline. The PATH kubectl is a Google Cloud dispatcher. | Downloaded, checked SHA-256 and executed native Kind 0.27.0, kubectl 1.32.2 and Helm 3.17.3 under `.tools`. |
| Terraform | PATH resolves to 1.7.4, below the roots' 1.8 minimum | Downloaded and verified native 1.10.5 in `.tools` to match CI. |
| curl and Go | curl 8.23.0, Go 1.24.2 | curl is used by the smoke test. Go can build Kind in CI. |
| GCP CLI | SDK 551.0.0, GKE auth plugin 0.5.10 | SDK version probe reported local Python and log-directory issues. Cloud auth and API access await the GCP phase. |
| Backstage tooling | Node 20.11.0, npm 10.4.0, Yarn Classic 1.22.19, Corepack 0.23.0 | Select supported versions against the Backstage release when a portal backend is introduced. |
| Optional CLIs | `gh`, `jq`, `argocd`, `crossplane`, and `k6` absent from PATH | Verify them when exercising their respective integrations. |
| Git metadata | No `.git` directory at the project root | Reviewed the extracted project files directly. |

### Implementation decisions

- Use the same payments request and Helm values locally and in CI. The lab compiles the request and requires its source file so a stale `out/payments.yaml` cannot make a deleted source request look deployable. The optional bucket flag remains a Terraform input.
- Pin the Kind node image by digest and match kubectl's minor version in CI. Keep the control plane and worker layout to exercise workload placement while running the entire stack on one workstation. [Kind v0.27.0 release](https://github.com/kubernetes-sigs/kind/releases/tag/v0.27.0)
- Build a unique local image tag, load it into Kind, and use `Never` for the lab's image pull policy. The rollout then tests the workstation build and surfaces a failed image load without contacting an image registry at runtime. Reset Helm input values to current chart defaults before applying the generated values and local image settings so previous overrides cannot leak into subsequent runs.
- Allow only `app/` and `requirements.txt` into the Docker build context, with Python caches and `.env` files excluded. This matches the Dockerfile's inputs and keeps workstation tools, Terraform working data and generated outputs out of the context.
- Apply the restricted namespace independently of the optional tenant config. Use UID and GID 10001 in the Pod security context to align the workload with the Dockerfile. Disabling service account token mounting and dropping capabilities remain appropriate for an HTTP service that uses no cluster API.
- Give the deployment a temporary kubeconfig, and check rollout status before opening a loopback port-forward. Verify the expected JSON and the request counter through the Service. This exercises kubelet probes, service selection and the application response. The temporary credentials and port-forward are scoped to the script. Keep shell scripts LF-terminated so Windows Git checkouts run in Bash.
- Use read-only Terraform lockfiles in CI so validation checks the reviewed provider selection. Recorded Windows amd64 checksums for the existing Google provider 6.50.0 in all three roots. The original lockfiles already covered Linux amd64. Backend-disabled initialization avoids accessing GCS state.

### Validation evidence

- [x] Read `README.md`, the implementation handbook and the project source. Reviewed application, requests, container build, CI, Terraform, Helm, Argo CD, Backstage and operations manifests.
- [x] Nine Python tests passed. Starlette emits one deprecation warning for the test client's `httpx` transport.
- [x] `generate.py` compiled the payments request and produced Helm values and Terraform variables.
- [x] Git Bash syntax check and Terraform recursive formatting check passed.
- [x] Uvicorn served the expected payments JSON over loopback. Helm strict lint passed, and generated small and medium values rendered with one and two replicas respectively.
- [x] `infra/bootstrap`, `infra/identity` and `infra/envs/dev` all passed Terraform validation and backend-disabled read-only initialization with the updated lockfiles.
- [x] Docker built the payments image and Kind loaded it into both nodes. Helm revision 1 rolled out in `pf-payments-dev`. The pod was `1/1 Running` with zero restarts. Service checks passed for `/readyz`, `/healthz`, `/` and `/metrics`.
- [x] A second run rebuilt with the final Docker context, reused the cluster, and advanced Helm to revision 2. All four Service checks passed again. The new pod was `1/1 Running` with zero restarts and ran as UID 10001.

## Phase 2 · GCP sandbox foundation

**Local preflight passed on 2026-12-19.** The project now follows a local-first roadmap. GCP is an optional documented path, and no cloud resources have been provisioned. See the [sandbox guide](docs/gcp-sandbox.md).

- Cloud SDK 551.0.0 runs in PowerShell with `CLOUDSDK_PYTHON` set to the installed Python. The standard ADC file was absent and `GOOGLE_APPLICATION_CREDENTIALS` was unset. No Terraform project, region, zone, or admin CIDR was configured in the session.
- The infrastructure identity root now validates that GitHub owner and repository IDs are digit strings before interpolating them into the federation condition. This catches names and malformed IDs early.
- `terraform fmt -check -recursive infra` passed. Bootstrap, identity, and dev all passed backend-disabled initialization with read-only lockfiles and `terraform validate`. The generator produced the payments storage input for the dev plan.
- A future cloud exercise starts with a read-only review of the selected project's billing status, enabled APIs and quotas, followed by a bootstrap plan. Review the plan and obtain approval before applying it. The dev root uses the bootstrap bucket under `envs/dev/core`. The identity root uses `identity/dev` and needs confirmed GitHub IDs before a live plan.
- A live sandbox passes acceptance after an approved apply, a follow-up plan with no unexpected changes, and live checks of GKE node readiness, private node networking, and Artifact Registry access.

## Local-first publishing

- [x] Document the Kind workflow as the default and move GCP setup to an optional guide.
- [x] Create the public [GitHub repository](https://github.com/vineetson/PlatformForge) and add the MIT license.
