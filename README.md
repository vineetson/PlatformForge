# PlatformForge

PlatformForge is a local-first internal developer platform lab. A service request becomes Helm values, then a Docker image and a running FastAPI service on Kind. The local workflow requires Docker and public dependency downloads. It needs no cloud credentials or GitHub account. See [PROGRESS.md](PROGRESS.md) for what has been validated.

## 1. Test and run locally

Use Python 3.12. From the project root run

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements-dev.txt
python -m pytest -q
python generate.py
python -m uvicorn app.main:app --port 8000
```

Open http://127.0.0.1:8000/docs and try /, /readyz, /healthz and /metrics. Stop with Ctrl+C. The sample request in requests/payments.yaml creates out/payments.yaml and out/services.tfvars.json locally. Try changing profile to medium and rerun the generator to see two replicas. Only the payments team and dev environment are enabled. Generated files are disposable. The Terraform variables are for the optional GCP sandbox.

On Windows PowerShell, use `py -3.12 -m venv .venv`, then run the Python commands above with `.venv\Scripts\python.exe` in place of `python`. The virtual environment can be used directly without activating it.

## 2. Exercise Kubernetes

Install Docker with a Linux container engine, Kind v0.27.0, kubectl v1.32.2, Helm v3.17.3 and curl. These are the Kubernetes tools used by CI. On Windows, use Ubuntu on WSL2 with Docker Desktop integration, or Git Bash with native Windows CLIs. Run the Python setup in the same environment as the lab. In Git Bash with a Windows virtual environment, set `PYTHON_BIN=./.venv/Scripts/python.exe` when invoking the script. In Bash with an active Linux/macOS virtual environment, the default `python3` will resolve inside that environment.

For the workspace-local Windows CLIs recorded in `PROGRESS.md`, open Git Bash after starting Docker Desktop and run these from the project root.

```bash
export PATH="$PWD/.tools:$PWD/.tools/helm/windows-amd64:/c/Program Files/Docker/Docker/resources/bin:$PATH"
export PYTHON_BIN=./.venv/Scripts/python.exe
```

```bash
bash scripts/local.sh
kind get kubeconfig --name platformforge > out/local.kubeconfig
kubectl --kubeconfig out/local.kubeconfig get pods -n pf-payments-dev
kubectl --kubeconfig out/local.kubeconfig port-forward -n pf-payments-dev service/payments 8000:80
```

The script creates or reuses the dedicated `platformforge` Kind cluster. It compiles the payments request, builds and loads a fresh image, and deploys the chart into a namespace that enforces the Kubernetes Restricted Pod Security Standard. The rollout and HTTP checks cover readiness, liveness, service identity and Prometheus metrics. The temporary kubeconfig and loopback port-forward are removed when the script exits. Set `LOCAL_PORT` if port 18080 is already in use. The example follow-up commands above export a kubeconfig under ignored `out/` for interactive use. The checks workflow repeats the deployment on a temporary runner and separately validates Terraform.

## Optional Backstage integration

Use an existing Backstage backend with the GitHub scaffolder module. In portal/template.yaml set YOUR_ORG and the repository name. Register the template and portal/team.yaml as catalog locations from the repository, allow Template and Group kinds and grant the GitHub App branch and PR access. Restrict execution to authorized payments developers with the Backstage permission policy. The static team field alone cannot authorize a user. Select Create and try a new slug such as orders. The template opens a request PR. CI validates the request. Additional services require their own approved Argo project, namespace and release wiring. Only payments has a release workflow here. No Backstage server is bundled.

## Optional GCP deployment

The [GCP sandbox guide](docs/gcp-sandbox.md) covers Terraform plans, GKE, GitHub workload identity, Artifact Registry and Argo CD. A GCP account is only needed for this optional path.

## Optional operations labs

Review platform/ individually. Apply `platform/namespace.yaml` before the optional `platform/tenant.yaml`. The tenant example needs a CNI that enforces NetworkPolicy and DNS, metrics and application allowances before enabling default-deny. The policy needs Kyverno. Monitoring resources need Prometheus Operator and matching selectors. Test the SLO query against actual metric labels. Set autoscaling=true in values before enabling scaling.yaml and confirm metrics-server. Secret sync requires ESO and an authorized store. Replace the Crossplane function version and install the v2 controller before testing the profile. The profile composes a ConfigMap. Run the k6 script only against your own lab. Follow handbook chapters 10–13 for drills and cleanup.

GitHub Actions runs the local Kind lab and validates Terraform without a cloud backend. Live GKE, Backstage, Argo CD and the optional add-ons require separate acceptance checks.

## License

[MIT](LICENSE)
