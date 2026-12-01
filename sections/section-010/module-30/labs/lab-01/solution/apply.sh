#!/usr/bin/env bash
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-169-lab-010-03-01}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
solution_directory="$(cd "$(dirname "$0")" && pwd)"
kubectl -n starfleet-169-010-03-01 set resources deployment probe -c web --requests=cpu=20m
kubectl -n starfleet-169-010-03-01 rollout status deployment/probe --timeout=180s
kubectl apply -f "$solution_directory/probe-hpa.yaml"
kubectl apply -f "$solution_directory/load.yaml"
kubectl -n starfleet-169-010-03-01 wait pod/load --for=condition=Ready --timeout=120s

replicas=0
for _ in $(seq 1 60); do
  replicas="$(kubectl -n starfleet-169-010-03-01 get hpa probe -o jsonpath='{.status.currentReplicas}')"
  [ "${replicas:-0}" -ge 2 ] && break
  sleep 5
done
[ "${replicas:-0}" -ge 2 ]
kubectl -n starfleet-169-010-03-01 rollout status deployment/probe --timeout=180s
