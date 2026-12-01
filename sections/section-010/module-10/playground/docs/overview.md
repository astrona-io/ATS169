# Playground Guide: Install With Helm, Change With Kustomize

This playground is a kind cluster with one control plane node and one worker node, and an empty namespace `starfleet`. The images `nginx:1.30.8-alpine` and `nginx:1.31.10-alpine` are already loaded on the nodes. Helm runs on your computer; the page Get Your Machine Ready shows how to install it.

## Connect to the playground

The terminal of the browser workspace is already connected. To work from a shell on your own computer instead, select the playground's kubeconfig and check the context:

```sh
export KUBECONFIG="$(astrona kubeconfig ats-169-playground-010-01)"
test "$(kubectl config current-context)" = "kind-astro-ats-169-playground-010-01" || exit 1
```

Helm uses the same kubeconfig and context as `kubectl`.

## Write and install the chart

Write the chart `~/beacon` as the page Helm Charts And Releases shows, then:

```sh
helm lint ~/beacon
helm template beacon ~/beacon --set replicaCount=2
helm install beacon ~/beacon -n starfleet --set replicaCount=2
helm list -n starfleet
kubectl -n starfleet get deployments,services,pods
```

To try the large starter chart instead, run `helm create demo` and install it with the pinned image, because its default image tag is older:

```sh
helm create demo
helm install demo ./demo -n starfleet --set image.tag=1.30.8-alpine
helm uninstall demo -n starfleet
```

## Upgrade, roll back, uninstall

```sh
helm upgrade beacon ~/beacon -n starfleet --reuse-values --set image.tag=1.31.10-alpine
helm get values beacon -n starfleet
helm history beacon -n starfleet
kubectl -n starfleet get secrets -l owner=helm --show-labels
helm rollback beacon 1 -n starfleet
helm uninstall beacon -n starfleet
```

## Kustomize

Write the base and the overlay as the page Kustomize Overlays shows, then:

```sh
kubectl kustomize ~/shuttle/overlays/prod
kubectl apply -k ~/shuttle/overlays/prod
kubectl -n starfleet get deployment shuttle --show-labels
kubectl delete -k ~/shuttle/overlays/prod
```

## Clean up

The summary page of the module removes the playground.
