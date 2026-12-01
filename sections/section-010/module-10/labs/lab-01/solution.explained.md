---
title: Why Each Step Works
order: 1
summary: What Helm stores for each revision, why --reuse-values matters, and what kubectl apply -k builds.
---

# Why Each Step Works

This page explains what each step of the solution changes in the cluster. Read it after you finished the lab, or when a check stays red and you want to know why.

## What the Helm checks read

Helm stores every revision of a release as a Secret named `sh.helm.release.v1.beacon.v<N>` in the namespace of the release. The Secret holds the chart, the values you passed and the rendered manifests. The `helm-install` check reads revision 1 and looks for `replicaCount: 2` among the values you passed. That is why the install itself must set the value: scaling the Deployment afterwards does not change what Helm recorded.

## Why --reuse-values keeps the replicas

`helm upgrade` starts from the chart defaults and adds only the values on its command line. Without `--reuse-values`, the upgrade to the new tag would set `replicaCount` back to the default 1. With it, Helm starts from the values of the last revision. The `helm-upgrade` check reads the deployed revision and needs both values, and then checks that the Deployment runs the new image with 2 ready pods. Passing both values with two `--set` flags, or a values file with both, works as well.

## What kubectl apply -k does

`kubectl apply -k` runs Kustomize on the folder, which loads the base from `../../base`, sets the namespace on every object, adds the label `env: prod` to every object and sets the replica count of `shuttle` to 3. Then it applies the result like `kubectl apply -f`, so each object gets the `kubectl.kubernetes.io/last-applied-configuration` annotation. The `kustomize-overlay` check reads that annotation and the labels of both the Deployment and the Service.
