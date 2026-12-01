#!/usr/bin/env bash
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-169-lab-010-02-01}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
lab_directory="$(cd "$(dirname "$0")/.." && pwd)"
kubectl apply --server-side -f "$lab_directory/bootstrap/manifests/flux-install.yaml"
kubectl apply -f "$lab_directory/bootstrap/manifests/start.yaml"
kubectl -n flux-system wait --for=condition=Available deployment --all --timeout=300s
kubectl -n gitea rollout status deployment/gitea --timeout=300s
kubectl -n gitea exec deploy/gitea -- gitea admin user create --username astrona --password 'fleet-pass-169' --email astrona@example.com --admin --must-change-password=false
kubectl -n gitea exec -i deploy/gitea -- sh -s < "$lab_directory/bootstrap/seed-repo.sh"
commit="$(kubectl -n gitea exec deploy/gitea -- git --git-dir=/var/lib/gitea/git/repositories/astrona/fleet.git rev-parse main)"
kubectl -n starfleet-169-010-02-01 create configmap fleet-start --from-literal=commit="$commit"
