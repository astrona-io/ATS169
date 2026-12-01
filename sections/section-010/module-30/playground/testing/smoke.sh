#!/usr/bin/env bash
set -euo pipefail
context="kind-astro-ats-169-playground-010-03"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
# grep -q quits at the first match; with pipefail that can kill the writer (SIGPIPE).
has() { grep "$@" >/dev/null; }
for _ in $(seq 1 30); do
  kubectl top pods -n starfleet >/dev/null 2>&1 && break
  sleep 5
done
kubectl top pods -n starfleet >/dev/null || fail 'kubectl top reads the Metrics API'
cat <<'EOF' | kubectl apply -f -
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: probe
  namespace: starfleet
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: probe
  minReplicas: 1
  maxReplicas: 4
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 50
---
apiVersion: v1
kind: Pod
metadata:
  name: load
  namespace: starfleet
  labels:
    app: load
spec:
  containers:
  - name: load
    image: docker.io/library/busybox:1.37.0
    command: ["/bin/sh", "-c", "while true; do wget -q -O /dev/null http://probe; done"]
EOF

replicas=0
for _ in $(seq 1 60); do
  replicas="$(kubectl -n starfleet get hpa probe -o jsonpath='{.status.currentReplicas}')"
  [ "${replicas:-0}" -ge 2 ] && break
  sleep 5
done
[ "${replicas:-0}" -ge 2 ]
kubectl -n starfleet rollout status deployment/probe --timeout=180s

kubectl -n starfleet get events --field-selector involvedObject.kind=HorizontalPodAutoscaler,involvedObject.name=probe,reason=SuccessfulRescale -o jsonpath='{.items[*].message}' | has 'above target' || fail 'the HPA recorded a scale-out event'
kubectl -n starfleet delete pod load --wait=true
kubectl -n starfleet delete hpa probe
kubectl -n starfleet scale deployment probe --replicas=1
echo 'PASS: smoke'
