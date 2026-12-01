# Sync An App From Git With Flux — Solution

You solve this lab with `kubectl` and `git`. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check passes as you finish its task.

## Step 1: create the GitRepository (check `source-ready`)

```sh
mkdir -p ~/flux
nano ~/flux/source.yaml
```

```yaml
apiVersion: source.toolkit.fluxcd.io/v1
kind: GitRepository
metadata:
  name: fleet
  namespace: starfleet-169-010-02-01
spec:
  interval: 1m
  url: http://gitea.gitea.svc.cluster.local:3000/astrona/fleet.git
  ref:
    branch: main
```

Save with Ctrl+O and Enter, and leave with Ctrl+X. Apply it and wait until it is ready:

```sh
kubectl apply -f ~/flux/source.yaml
kubectl -n starfleet-169-010-02-01 wait gitrepository/fleet --for=condition=Ready --timeout=2m
kubectl -n starfleet-169-010-02-01 get gitrepository fleet
```

`READY` shows `True`, and `STATUS` names the revision `main@sha1:...` that source-controller fetched.

## Step 2: create the Kustomization (check `synced`)

```sh
nano ~/flux/sync.yaml
```

```yaml
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: fleet
  namespace: starfleet-169-010-02-01
spec:
  interval: 5m
  sourceRef:
    kind: GitRepository
    name: fleet
  path: ./apps
  prune: true
```

```sh
kubectl apply -f ~/flux/sync.yaml
kubectl -n starfleet-169-010-02-01 wait kustomization/fleet --for=condition=Ready --timeout=3m
kubectl -n starfleet-169-010-02-01 get deployments,services --show-labels
```

`relay` shows `2/2`, and its labels include `kustomize.toolkit.fluxcd.io/name=fleet`.

## Step 3: change relay through Git (check `git-change`)

Gitea runs inside the cluster. Open a tunnel in a third terminal and leave it running:

```sh
kubectl -n gitea port-forward svc/gitea 3000:3000
```

Clone the repository, change the replica count and push. Git asks for the password `fleet-pass-169` when you push:

```sh
git clone http://astrona@localhost:3000/astrona/fleet.git ~/fleet
cd ~/fleet
sed -i 's/replicas: 2/replicas: 3/' apps/deployment.yaml
git diff
git -c user.name=Astrona -c user.email=astrona@example.com commit -am 'Scale relay to 3 replicas'
git push
```

Flux fetches the repository every minute. To skip the wait, ask it to act now, then watch the new revision arrive:

```sh
kubectl -n starfleet-169-010-02-01 annotate gitrepository fleet reconcile.fluxcd.io/requestedAt="$(date +%s)" --overwrite
kubectl -n starfleet-169-010-02-01 get gitrepository,kustomization fleet
kubectl -n starfleet-169-010-02-01 rollout status deployment/relay
```

Both objects show the revision of your commit, and `relay` shows `3/3`.

## Check your work

```sh
astrona submit
```

Every check passes.
