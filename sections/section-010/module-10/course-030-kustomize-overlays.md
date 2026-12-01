# Kustomize Overlays

Helm needs a chart with templates. Many teams keep their manifests as plain YAML instead, and only need a few changes per environment: another namespace, more replicas, an extra label. Kustomize is made for that. It is built into `kubectl`, so you already have it. This part builds a production overlay for the application `shuttle`.

## Base and overlay

Kustomize works with folders that each hold a file called `kustomization.yaml`:

- A **base** lists plain manifests that work on their own.
- An **overlay** points at a base and lists changes, such as a namespace, a replica count, labels, an image tag or a patch.

Kustomize reads the overlay, loads the base, applies the changes and prints the result. The base files never change, and there are no templates or placeholders: every file is valid Kubernetes YAML.

![Diagram: the base folder with deployment.yaml and service.yaml, the overlay prod adding namespace, replicas 3, the label env prod and an image tag, and kubectl apply -k sending the result to the cluster](images/kustomize-overlay.svg)

## Write the base

Make the folders:

```sh
mkdir -p ~/shuttle/base ~/shuttle/overlays/prod
```

`~/shuttle/base/deployment.yaml` is an ordinary Deployment with one replica and no namespace:

```yaml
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
        ports:
        - containerPort: 80
```

`~/shuttle/base/service.yaml` is an ordinary Service:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: shuttle
  labels:
    app: shuttle
spec:
  selector:
    app: shuttle
  ports:
  - port: 80
    targetPort: 80
```

`~/shuttle/base/kustomization.yaml` lists the two files:

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
- deployment.yaml
- service.yaml
```

## Write the overlay

`~/shuttle/overlays/prod/kustomization.yaml` points at the base and lists the changes for production:

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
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
```

Each field is one kind of change:

- `namespace` puts every object into `starfleet`.
- `labels` adds the label `env: prod` to every object. With only `pairs`, it changes `metadata.labels` and leaves the selectors alone, which keeps the Deployment's selector stable.
- `replicas` sets the replica count of the Deployment `shuttle`.
- `images` changes the tag of every container that uses the image `docker.io/library/nginx`.

For changes these fields do not cover, an overlay can list `patches`: a small piece of YAML that Kustomize merges into a matching object.

## Build and apply

`kubectl kustomize` prints the result without touching the cluster, like `helm template`:

```sh
kubectl kustomize ~/shuttle/overlays/prod
```

```text
apiVersion: v1
kind: Service
metadata:
  labels:
    app: shuttle
    env: prod
  name: shuttle
  namespace: starfleet
spec:
  ports:
  - port: 80
    targetPort: 80
  selector:
    app: shuttle
---
apiVersion: apps/v1
kind: Deployment
metadata:
  labels:
    app: shuttle
    env: prod
  name: shuttle
  namespace: starfleet
spec:
  replicas: 3
  selector:
    matchLabels:
      app: shuttle
  template:
    metadata:
      labels:
        app: shuttle
    spec:
      containers:
      - image: docker.io/library/nginx:1.31.10-alpine
        name: web
        ports:
        - containerPort: 80
```

Every change from the overlay is there. `kubectl apply -k` builds the same output and applies it, like `kubectl apply -f`:

```sh
kubectl apply -k ~/shuttle/overlays/prod
kubectl -n starfleet get deployment shuttle --show-labels
```

```text
service/shuttle created
deployment.apps/shuttle created
NAME      READY   UP-TO-DATE   AVAILABLE   AGE   LABELS
shuttle   3/3     3            3           2s    app=shuttle,env=prod
```

A second overlay, say `overlays/test` with one replica and the namespace `test`, reuses the same base. `kubectl delete -k ~/shuttle/overlays/prod` removes what the overlay made.

## Helm or Kustomize

The two tools solve the same problem in different ways, and many teams use both:

| | Helm | Kustomize |
|---|---|---|
| Input | A chart: templates plus `values.yaml` | Plain manifests plus `kustomization.yaml` |
| Changes per environment | Values files | Overlays |
| Tracks installs | Yes: releases, history, rollback | No: applies like `kubectl apply` |
| Installed with | The `helm` command | Built into `kubectl` (`-k`) |
| Good for | Sharing a package with many users | Your own manifests with small changes |

Most open source projects publish a Helm chart, so you often install other people's software with Helm. For your own application, plain manifests with Kustomize overlays are often enough. The YAML course compared Helm values files and Kustomize overlays as two ways to keep settings per environment; you have now used both.

## Common pitfalls

> [!WARNING]
> - `kubectl apply -f` on the overlay folder applies the `kustomization.yaml` file itself and fails. Use `-k` for a folder with a `kustomization.yaml`.
> - Paths in `resources` are relative to the folder of the `kustomization.yaml`, so an overlay two levels down points at `../../base`.
> - `commonLabels` (older, now deprecated) also changes selectors. Changing the selector of an existing Deployment fails, because a selector cannot change. Use `labels` with `pairs`.
> - Kustomize does not track what it applied. Removing a file from the base does not delete the object from the cluster; delete it yourself.
