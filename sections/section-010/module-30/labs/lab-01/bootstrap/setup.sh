#!/usr/bin/env bash
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-169-lab-010-03-01}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
lab_directory="$(cd "$(dirname "$0")/.." && pwd)"
kubectl apply -f "$lab_directory/bootstrap/manifests/start.yaml"
kubectl -n starfleet-169-010-03-01 rollout status deployment/probe --timeout=180s
kubectl -n kube-system rollout status deployment/metrics-server --timeout=300s
for _ in $(seq 1 60); do
  kubectl get apiservice v1beta1.metrics.k8s.io >/dev/null 2>&1 && break
  sleep 5
done
kubectl wait --for=condition=Available apiservice/v1beta1.metrics.k8s.io --timeout=300s
