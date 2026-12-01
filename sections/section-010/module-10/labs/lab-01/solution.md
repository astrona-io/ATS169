# Install With Helm, Patch With Kustomize — Solution

You solve this lab with `helm`, `nano` and `kubectl apply -k`. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check passes as you finish its task.

## Step 1: look at the chart

```sh
helm show values ~/resources/charts/beacon
helm template beacon ~/resources/charts/beacon --set replicaCount=2 | grep -E 'replicas|image'
```

The defaults are one replica and the tag `1.30.8-alpine`. The rendered Deployment shows `replicas: 2`.

## Step 2: install the release (check `helm-install`)

```sh
helm install beacon ~/resources/charts/beacon -n starfleet-169-010-01-01 --set replicaCount=2
kubectl -n starfleet-169-010-01-01 rollout status deployment/beacon
helm list -n starfleet-169-010-01-01
```

`helm list` shows `beacon` at revision 1 with the status `deployed`.

## Step 3: upgrade the release (check `helm-upgrade`)

Keep the earlier values with `--reuse-values` and change only the tag:

```sh
helm upgrade beacon ~/resources/charts/beacon -n starfleet-169-010-01-01 --reuse-values --set image.tag=1.31.10-alpine
kubectl -n starfleet-169-010-01-01 rollout status deployment/beacon
helm get values beacon -n starfleet-169-010-01-01
helm history beacon -n starfleet-169-010-01-01
```

`helm get values` prints both `replicaCount: 2` and `tag: 1.31.10-alpine`, and the history shows revision 2 as `deployed`.

## Step 4: write and apply the overlay (check `kustomize-overlay`)

```sh
nano ~/resources/shuttle/overlays/prod/kustomization.yaml
```

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
namespace: starfleet-169-010-01-01
resources:
- ../../base
labels:
- pairs:
    env: prod
replicas:
- name: shuttle
  count: 3
```

Save with Ctrl+O and Enter, and leave with Ctrl+X. Preview, then apply:

```sh
kubectl kustomize ~/resources/shuttle/overlays/prod
kubectl apply -k ~/resources/shuttle/overlays/prod
kubectl -n starfleet-169-010-01-01 rollout status deployment/shuttle
kubectl -n starfleet-169-010-01-01 get deployments,services --show-labels
```

`shuttle` shows `3/3`, and both objects carry `env=prod`.

## Check your work

```sh
astrona submit
```

Every check passes.
