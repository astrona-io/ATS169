# Flux Sources And Kustomizations

Flux is a GitOps agent made of controllers. Each controller watches one kind of object and does one job. This part looks at the controllers in your playground, then points Flux at the Git repository `fleet` and lets it deploy the application `relay`.

## The Flux controllers

Flux runs in the namespace `flux-system`. In your playground it was installed from the `install.yaml` file of the Flux release, which you apply with `kubectl apply`:

```sh
kubectl -n flux-system get deployments
```

```text
NAME                          READY   UP-TO-DATE   AVAILABLE   AGE
helm-controller               1/1     1            1           3m43s
image-automation-controller   1/1     1            1           3m43s
image-reflector-controller    1/1     1            1           3m43s
kustomize-controller          1/1     1            1           3m43s
notification-controller       1/1     1            1           3m43s
source-controller             1/1     1            1           3m43s
source-watcher                1/1     1            1           3m43s
```

This module uses two of them:

- **source-controller** fetches sources, such as a Git repository, and stores each version as an artifact.
- **kustomize-controller** builds the manifests from an artifact with Kustomize and applies them.

The others install Helm charts, update image tags in Git and send notifications. Flux adds its own object types to the API, such as `GitRepository` and `Kustomization`; you write them in YAML like any other object. The `flux` command, with `flux bootstrap` and `flux get`, is a convenience on top; this module uses only `kubectl`.

![Diagram: the Git repository fleet in Gitea; source-controller reads it through a GitRepository and stores an artifact; kustomize-controller builds the artifact through a Kustomization and applies the Deployment relay into starfleet](images/flux-flow.svg)

## The Git repository

Gitea is a small Git server. In your playground it runs as the Deployment `gitea` in the namespace `gitea`, and the Service gives it the address `http://gitea.gitea.svc.cluster.local:3000` inside the cluster. The repository `astrona/fleet` holds the manifests of the application in the folder `apps`:

```text
apps/deployment.yaml   Deployment relay, 2 replicas, namespace starfleet
apps/service.yaml      Service relay, namespace starfleet
```

The repository is public, so Flux can read it without a password. For a private repository you put the credentials in a Secret and name it in `spec.secretRef` of the `GitRepository`.

## Point Flux at the repository

A `GitRepository` tells source-controller what to fetch and how often. Create `source.yaml`:

```yaml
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
```

`interval: 1m` means source-controller checks the branch `main` for new commits every minute. Apply it and wait until it is ready:

```sh
kubectl apply -f source.yaml
kubectl -n starfleet wait gitrepository/fleet --for=condition=Ready --timeout=2m
kubectl -n starfleet get gitrepositories
```

```text
gitrepository.source.toolkit.fluxcd.io/fleet created
gitrepository.source.toolkit.fluxcd.io/fleet condition met
NAME    URL                                                           AGE   READY   STATUS
fleet   http://gitea.gitea.svc.cluster.local:3000/astrona/fleet.git   1s    True    stored artifact for revision 'main@sha1:854faf8a62b8ce27a178660628cbfaaff1813e28'
```

The revision is the branch and the commit hash. Nothing runs yet: a source only fetches.

## Apply what the repository holds

A Flux `Kustomization` tells kustomize-controller which source to use, which folder to build and how often to check the cluster. It is a Flux object, not the `kustomization.yaml` file that the Kustomize tool reads, though Flux builds the folder with Kustomize. A folder without a `kustomization.yaml`, like `apps`, gets one generated with every manifest in it. Create `sync.yaml`:

```yaml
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
```

`interval: 5m` is how often Flux compares the cluster with Git even when nothing new was committed. `prune: true` deletes objects from the cluster when their file is removed from Git. Apply it:

```sh
kubectl apply -f sync.yaml
kubectl -n starfleet wait kustomization/fleet --for=condition=Ready --timeout=2m
kubectl -n starfleet get kustomizations
kubectl -n starfleet get deployments,services --show-labels
```

```text
kustomization.kustomize.toolkit.fluxcd.io/fleet created
kustomization.kustomize.toolkit.fluxcd.io/fleet condition met
NAME    AGE   READY   STATUS
fleet   1s    True    Applied revision: main@sha1:854faf8a62b8ce27a178660628cbfaaff1813e28
NAME                    READY   UP-TO-DATE   AVAILABLE   AGE   LABELS
deployment.apps/relay   0/2     2            0           0s    app=relay,kustomize.toolkit.fluxcd.io/name=fleet,kustomize.toolkit.fluxcd.io/namespace=starfleet

NAME            TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)   AGE   LABELS
service/relay   ClusterIP   10.96.115.250   <none>        80/TCP    0s    app=relay,kustomize.toolkit.fluxcd.io/name=fleet,kustomize.toolkit.fluxcd.io/namespace=starfleet
```

You never applied `relay` yourself. Flux did, and labelled each object with the `Kustomization` that owns it. `lastAppliedRevision` in the status shows which commit is running:

```sh
kubectl -n starfleet get kustomization fleet -o jsonpath='{.status.lastAppliedRevision}'; echo
```

```text
main@sha1:854faf8a62b8ce27a178660628cbfaaff1813e28
```

## Common pitfalls

> [!WARNING]
> - The `kind` of a Flux sync object is `Kustomization` with the API group `kustomize.toolkit.fluxcd.io`. The `kustomization.yaml` file with `kustomize.config.k8s.io` is a different thing: a file Kustomize reads, which you never apply to the API server.
> - The URL in a `GitRepository` must work from inside the cluster. `localhost` on your computer is not reachable from the source-controller pod.
> - `path` is relative to the root of the repository. A wrong path makes the `Kustomization` fail with a message that the folder is not found.
