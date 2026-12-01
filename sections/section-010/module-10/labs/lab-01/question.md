# Install With Helm, Patch With Kustomize

The namespace `starfleet-169-010-01-01` is empty. The chart `~/resources/charts/beacon` and the Kustomize base `~/resources/shuttle/base` are in the lab terminal.

1. Install the chart as the release `beacon` in `starfleet-169-010-01-01` with `replicaCount` set to 2.
2. Upgrade the release so it runs the image tag `1.31.10-alpine`, still with 2 replicas.
3. Write `~/resources/shuttle/overlays/prod/kustomization.yaml`. It uses the base, puts every object into `starfleet-169-010-01-01`, sets 3 replicas for the Deployment `shuttle` and adds the label `env: prod` to every object. Apply it with `kubectl apply -k`.

You are done when `astrona submit --watch` shows every check passing. Do not edit the chart or the files of the base, and do not change the objects with `kubectl edit` or `kubectl scale`.
