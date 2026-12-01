#!/usr/bin/env bash
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-169-lab-010-01-01}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
solution_directory="$(cd "$(dirname "$0")" && pwd)"
helm install beacon "$solution_directory/charts/beacon" -n starfleet-169-010-01-01 --set replicaCount=2
kubectl -n starfleet-169-010-01-01 rollout status deployment/beacon --timeout=180s
helm upgrade beacon "$solution_directory/charts/beacon" -n starfleet-169-010-01-01 --reuse-values --set image.tag=1.31.10-alpine
kubectl -n starfleet-169-010-01-01 rollout status deployment/beacon --timeout=180s
kubectl apply -k "$solution_directory/shuttle/overlays/prod"
kubectl -n starfleet-169-010-01-01 rollout status deployment/shuttle --timeout=180s
