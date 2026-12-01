#!/usr/bin/env bash
set -euo pipefail
context="kind-astro-ats-169-playground-010-01"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
# grep -q quits at the first match; with pipefail that can kill the writer (SIGPIPE).
has() { grep "$@" >/dev/null; }
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
mkdir -p "$work/beacon/templates" "$work/shuttle/base" "$work/shuttle/overlays/prod"
cat > "$work/beacon/Chart.yaml" <<'EOF'
apiVersion: v2
name: beacon
version: 1.0.0
appVersion: "1.30.8"
EOF
cat > "$work/beacon/values.yaml" <<'EOF'
replicaCount: 1
image:
  repository: docker.io/library/nginx
  tag: 1.30.8-alpine
EOF
cat > "$work/beacon/templates/deployment.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels:
      app: {{ .Release.Name }}
  template:
    metadata:
      labels:
        app: {{ .Release.Name }}
    spec:
      containers:
      - name: web
        image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
EOF
helm lint "$work/beacon" >/dev/null
helm template beacon "$work/beacon" --set replicaCount=2 | has 'replicas: 2' || fail 'template renders values'
helm install beacon "$work/beacon" -n starfleet --set replicaCount=2 >/dev/null
kubectl -n starfleet rollout status deployment/beacon --timeout=180s
helm upgrade beacon "$work/beacon" -n starfleet --reuse-values --set image.tag=1.31.10-alpine >/dev/null
kubectl -n starfleet rollout status deployment/beacon --timeout=180s
[ "$(kubectl -n starfleet get deployment beacon -o jsonpath='{.spec.replicas}')" = 2 ] || fail 'reuse-values keeps replicas'
kubectl -n starfleet get secret sh.helm.release.v1.beacon.v2 >/dev/null || fail 'revision 2 secret'
helm rollback beacon 1 -n starfleet >/dev/null
helm history beacon -n starfleet | has 'Rollback to 1' || fail 'rollback revision'
helm uninstall beacon -n starfleet >/dev/null
cat > "$work/shuttle/base/deployment.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: shuttle
  labels:
    app: shuttle
spec:
  replicas: 1
  selector:
    matchLabels:
      app: shuttle
  template:
    metadata:
      labels:
        app: shuttle
    spec:
      containers:
      - name: web
        image: docker.io/library/nginx:1.30.8-alpine
EOF
printf 'resources:\n- deployment.yaml\n' > "$work/shuttle/base/kustomization.yaml"
cat > "$work/shuttle/overlays/prod/kustomization.yaml" <<'EOF'
namespace: starfleet
resources:
- ../../base
labels:
- pairs:
    env: prod
replicas:
- name: shuttle
  count: 3
images:
- name: docker.io/library/nginx
  newTag: 1.31.10-alpine
EOF
kubectl apply -k "$work/shuttle/overlays/prod"
kubectl -n starfleet rollout status deployment/shuttle --timeout=180s
[ "$(kubectl -n starfleet get deployment shuttle -o jsonpath='{.metadata.labels.env}/{.status.readyReplicas}')" = prod/3 ] || fail 'overlay applied'
kubectl delete -k "$work/shuttle/overlays/prod"
echo 'PASS: smoke'
