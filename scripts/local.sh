#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
python_bin=${PYTHON_BIN:-python3}
missing=0
for tool in docker kind helm kubectl curl "$python_bin"; do
  if ! command -v "$tool" >/dev/null; then
    echo "Missing $tool" >&2
    missing=1
  fi
done
if (( missing )); then exit 1; fi

if [[ $(docker info --format '{{.OSType}}') != linux ]]; then
  echo 'Start Docker and select a Linux container engine.' >&2
  exit 1
fi

if [[ ! -f requests/payments.yaml ]]; then
  echo 'The local lab requires requests/payments.yaml.' >&2
  exit 1
fi
"$python_bin" generate.py
helm lint charts/service -f out/payments.yaml --strict

kubeconfig=$(mktemp)
forward_log=$(mktemp)
forward=
cleanup() {
  if [[ -n $forward ]]; then
    kill "$forward" 2>/dev/null || true
    wait "$forward" 2>/dev/null || true
  fi
  rm -f "$kubeconfig" "$forward_log"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
export KUBECONFIG=$kubeconfig
if command -v cygpath >/dev/null; then
  export KUBECONFIG=$(cygpath -w "$kubeconfig")
fi

clusters=$(kind get clusters)
if ! grep -qx platformforge <<< "$clusters"; then
  kind create cluster --name platformforge --config kind.yaml --wait 5m \
    --image kindest/node:v1.32.2@sha256:f226345927d7e348497136874b6d207e0b32cc52154ad8323129352923a3142f
fi
kind get kubeconfig --name platformforge > "$kubeconfig"
namespace=pf-payments-dev
tag=local-$(date +%s)-$$
docker build -t payments-api:"$tag" .
kind load docker-image payments-api:"$tag" --name platformforge
kubectl apply -f platform/namespace.yaml
helm upgrade --install payments charts/service -n "$namespace" -f out/payments.yaml \
  --reset-values --set-string image.tag="$tag" --set-string image.pullPolicy=Never \
  --wait --timeout 4m
kubectl -n "$namespace" rollout status deployment/payments --timeout=60s

port=${LOCAL_PORT:-18080}
kubectl -n "$namespace" port-forward --address 127.0.0.1 service/payments "$port:80" > "$forward_log" 2>&1 &
forward=$!
for ((attempt=0; attempt<15; attempt++)); do
  if grep -q '^Forwarding from 127\.0\.0\.1:' "$forward_log"; then break; fi
  if ! kill -0 "$forward" 2>/dev/null; then break; fi
  sleep 1
done
if ! grep -q '^Forwarding from 127\.0\.0\.1:' "$forward_log"; then
  cat "$forward_log" >&2
  exit 1
fi
base_url=http://127.0.0.1:$port
curl -fsS --max-time 10 "$base_url/readyz" | "$python_bin" -c 'import json, sys; assert json.load(sys.stdin)["ready"] is True'
curl -fsS --max-time 10 "$base_url/healthz" | "$python_bin" -c 'import json, sys; assert json.load(sys.stdin)["ok"] is True'
curl -fsS --max-time 10 "$base_url/" | "$python_bin" -c 'import json, sys; assert json.load(sys.stdin)["service"] == "payments"'
metrics=$(curl -fsS --max-time 10 "$base_url/metrics")
grep -q '^http_requests_total{' <<< "$metrics"
echo 'Payments readiness, health, service identity and request metrics passed.'
kubectl -n "$namespace" get pods
