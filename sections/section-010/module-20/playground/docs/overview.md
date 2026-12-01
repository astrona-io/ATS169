# Playground Guide: Deliver An App With Flux

This playground is a kind cluster with one control plane node and one worker node.

- Flux v2.10.1 runs in the namespace `flux-system`.
- Gitea, a small Git server, runs in the namespace `gitea`. It holds the public repository `astrona/fleet` with the manifests of the application `relay` in the folder `apps`.
- The namespace `starfleet` is empty. Flux deploys `relay` there once you point it at the repository.

The Gitea user is `astrona` with the password `fleet-pass-169`. Inside the cluster the repository is at `http://gitea.gitea.svc.cluster.local:3000/astrona/fleet.git`.

## Connect to the playground

The terminal of the browser workspace is already connected. To work from a shell on your own computer instead, select the playground's kubeconfig and check the context:

```sh
export KUBECONFIG="$(astrona kubeconfig ats-169-playground-010-02)"
test "$(kubectl config current-context)" = "kind-astro-ats-169-playground-010-02" || exit 1
```

## Look at Flux and Gitea

```sh
kubectl -n flux-system get deployments
kubectl get crds | grep fluxcd
kubectl -n gitea get deployments,services
```

## Point Flux at the repository

Write `~/flux/source.yaml` and `~/flux/sync.yaml` as the page Flux Sources And Kustomizations shows, then:

```sh
kubectl apply -f ~/flux/source.yaml
kubectl -n starfleet get gitrepositories
kubectl apply -f ~/flux/sync.yaml
kubectl -n starfleet get kustomizations
kubectl -n starfleet get deployments,services
```

## Change the app through Git

Open a tunnel to Gitea in a second terminal and leave it running:

```sh
kubectl -n gitea port-forward svc/gitea 3000:3000
```

Back in the first terminal, clone, change, commit and push. Git asks for the password `fleet-pass-169` when you push:

```sh
git clone http://astrona@localhost:3000/astrona/fleet.git ~/fleet
cd ~/fleet
sed -i 's/replicas: 2/replicas: 3/' apps/deployment.yaml
git diff
git commit -am 'Scale relay to 3 replicas'
git push
```

Ask Flux to act now instead of waiting for the interval, then watch the change arrive:

```sh
kubectl -n starfleet annotate gitrepository fleet reconcile.fluxcd.io/requestedAt="$(date +%s)" --overwrite
kubectl -n starfleet get gitrepository,kustomization fleet
kubectl -n starfleet get deployment relay
```

## Clean up

Deleting the `Kustomization` with `prune: true` also deletes the objects it applied:

```sh
kubectl -n starfleet delete kustomization fleet
kubectl -n starfleet delete gitrepository fleet
```

The summary page of the module removes the playground.
