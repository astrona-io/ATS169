#!/usr/bin/env bash
set -euo pipefail
context="kind-astro-ats-169-playground-010-02"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
cat <<'EOF' | kubectl apply -f -
apiVersion: source.toolkit.fluxcd.io/v1
kind: GitRepository
metadata:
  name: fleet
  namespace: starfleet
spec:
  interval: 1m
  url: http://gitea.gitea.svc.cluster.local:3000/astrona/fleet.git
  ref:
    branch: main
---
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: fleet
  namespace: starfleet
spec:
  interval: 5m
  sourceRef:
    kind: GitRepository
    name: fleet
  path: ./apps
  prune: true
EOF
kubectl -n starfleet wait gitrepository/fleet --for=condition=Ready --timeout=180s
kubectl -n starfleet wait kustomization/fleet --for=condition=Ready --timeout=300s
kubectl -n starfleet rollout status deployment/relay --timeout=180s
[ "$(kubectl -n starfleet get deployment relay -o jsonpath='{.metadata.labels.kustomize\.toolkit\.fluxcd\.io/name}')" = fleet ] || fail 'relay applied by Flux'
kubectl -n gitea exec -i deploy/gitea -- sh -s <<'EOF'
# Runs inside the Gitea pod: clones astrona/fleet, sets relay to 3 replicas, pushes.
set -eu
auth='astrona:fleet-pass-169'
work=$(mktemp -d)
cd "$work"
git clone -q "http://$auth@localhost:3000/astrona/fleet.git" fleet
cd fleet
sed -i 's/replicas: 2/replicas: 3/' apps/deployment.yaml
git -c user.name=Astrona -c user.email=astrona@example.com commit -q -am 'Scale relay to 3 replicas'
git push -q origin main
cd / && rm -rf "$work"
EOF
head="$(kubectl -n gitea exec deploy/gitea -- git --git-dir=/var/lib/gitea/git/repositories/astrona/fleet.git rev-parse main)"
kubectl -n starfleet annotate gitrepository fleet reconcile.fluxcd.io/requestedAt="$(date +%s)" --overwrite
for _ in $(seq 1 60); do
  rev="$(kubectl -n starfleet get kustomization fleet -o jsonpath='{.status.lastAppliedRevision}')"
  [ "$rev" = "main@sha1:$head" ] && break
  sleep 3
done
[ "$rev" = "main@sha1:$head" ] || fail 'Flux applied the new commit'
kubectl -n starfleet rollout status deployment/relay --timeout=180s
[ "$(kubectl -n starfleet get deployment relay -o jsonpath='{.status.readyReplicas}')" = 3 ] || fail 'relay runs 3 replicas'
kubectl -n starfleet delete kustomization fleet --wait=true
kubectl -n starfleet delete gitrepository fleet
kubectl -n starfleet wait --for=delete deployment/relay --timeout=120s || fail 'prune removed relay'
echo 'PASS: smoke'
