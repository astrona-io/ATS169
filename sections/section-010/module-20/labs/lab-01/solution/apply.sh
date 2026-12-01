#!/usr/bin/env bash
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-169-lab-010-02-01}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
solution_directory="$(cd "$(dirname "$0")" && pwd)"
kubectl apply -f "$solution_directory/source.yaml"
kubectl -n starfleet-169-010-02-01 wait gitrepository/fleet --for=condition=Ready --timeout=180s
kubectl apply -f "$solution_directory/sync.yaml"
kubectl -n starfleet-169-010-02-01 wait kustomization/fleet --for=condition=Ready --timeout=300s
kubectl -n gitea exec -i deploy/gitea -- sh -s < "$solution_directory/change-replicas.sh"
head="$(kubectl -n gitea exec deploy/gitea -- git --git-dir=/var/lib/gitea/git/repositories/astrona/fleet.git rev-parse main)"
kubectl -n starfleet-169-010-02-01 annotate gitrepository fleet reconcile.fluxcd.io/requestedAt="$(date +%s)" --overwrite
rev=''
for _ in $(seq 1 60); do
  rev="$(kubectl -n starfleet-169-010-02-01 get kustomization fleet -o jsonpath='{.status.lastAppliedRevision}')"
  [ "$rev" = "main@sha1:$head" ] && break
  sleep 3
done
[ "$rev" = "main@sha1:$head" ]
kubectl -n starfleet-169-010-02-01 rollout status deployment/relay --timeout=180s
