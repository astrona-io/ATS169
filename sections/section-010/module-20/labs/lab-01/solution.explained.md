---
title: Why Each Step Works
order: 1
summary: What source-controller and kustomize-controller do with the two objects, and how the checks tell a Git change from a manual one.
---

# Why Each Step Works

This page explains what each step of the solution changes in the cluster. Read it after you finished the lab, or when a check stays red and you want to know why.

## The GitRepository

source-controller sees the new `GitRepository`, clones the branch `main` from the URL and stores the files as an **artifact**: a packed copy of the commit inside the cluster. The status records the commit as `status.artifact.revision`, in the form `main@sha1:<commit>`, and the `Ready` condition turns `True`. The `source-ready` check reads the URL, the branch and that condition. The repository is public, so no Secret is needed.

## The Kustomization

kustomize-controller sees the `Kustomization`, takes the artifact of the `GitRepository` `fleet`, builds the folder `./apps` and applies the result with server-side apply. The folder has no `kustomization.yaml`, so Flux makes one that lists every manifest. Every object it applies gets the labels `kustomize.toolkit.fluxcd.io/name` and `kustomize.toolkit.fluxcd.io/namespace`, and the status records `status.lastAppliedRevision`. The `synced` check reads the source, the path, the `Ready` condition and the label on `relay`. With `prune: true`, Flux also deletes objects that you remove from Git.

## The change through Git

The lab wrote down the commit at the start. The `git-change` check reads the newest commit on `main` in Gitea, checks that it differs from the start and that `apps/deployment.yaml` there sets 3 replicas. Then it checks that both Flux objects report exactly that commit and that `relay` runs 3 ready pods. A `kubectl scale` alone never passes: Git still says 2, and the next reconcile sets 2 again.

The annotation `reconcile.fluxcd.io/requestedAt` only makes Flux act at once. Without it the change arrives within the interval of one minute for the source.
