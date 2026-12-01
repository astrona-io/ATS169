---
title: Common Mistakes
order: 2
summary: The mistakes that keep a check red in this lab, and how to fix each one.
---

# Common Mistakes

Each mistake below keeps one check red.

## The release is in another namespace

Without `-n starfleet-169-010-01-01`, Helm installs into the namespace of your context, usually `default`. Remove it with `helm uninstall beacon` (in that namespace) and install again with `-n starfleet-169-010-01-01`.

## `helm-install` stays red after kubectl scale

The check reads the values of revision 1. Uninstall the release and install it again with `--set replicaCount=2`.

## `helm-upgrade` says the revision lost replicaCount

The upgrade ran without `--reuse-values`, so the Deployment dropped to one pod. Run the upgrade again with `--reuse-values --set replicaCount=2 --set image.tag=1.31.10-alpine`.

## `kubectl apply -f` on the overlay fails

`-f` reads files as manifests, and `kustomization.yaml` is not a Kubernetes object. Use `kubectl apply -k` on the folder.

## The Deployment selector cannot change

An overlay with `commonLabels` also changes the selector. If you applied one first, delete the objects with `kubectl -n starfleet-169-010-01-01 delete deployment,service shuttle` and apply the overlay with `labels` and `pairs`.
