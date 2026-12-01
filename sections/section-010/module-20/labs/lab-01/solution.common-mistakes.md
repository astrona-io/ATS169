---
title: Common Mistakes
order: 2
summary: The mistakes that keep a check red in this lab, and how to fix each one.
---

# Common Mistakes

Each mistake below keeps one check red.

## The GitRepository is not Ready

Read the message with `kubectl -n starfleet-169-010-02-01 describe gitrepository fleet`. `couldn't find remote ref "refs/heads/master"` means the branch is wrong; set `ref.branch: main`. A name resolution error means a typo in the URL; it must be `http://gitea.gitea.svc.cluster.local:3000/astrona/fleet.git`, with `gitea` twice. The `localhost:3000` address works only for your port-forward, not inside the cluster.

## The Kustomization is Ready, but relay is missing

The path points at the wrong folder. Set `path: ./apps` and apply the file again.

## Git cannot connect to localhost:3000

The port-forward is not running. Start `kubectl -n gitea port-forward svc/gitea 3000:3000` in its own terminal and keep it open while you clone and push.

## The push is rejected

`git push` asks for a user and a password. Clone with `astrona@` in the URL so Git knows the user, and give the password `fleet-pass-169`.

## `git-change` says Flux has not applied the newest commit

Flux fetches the source once a minute. Wait a minute, or set the annotation `reconcile.fluxcd.io/requestedAt` on the `GitRepository`, then check the revisions with `kubectl -n starfleet-169-010-02-01 get gitrepository,kustomization fleet`.

## relay goes back to 2 replicas

You scaled the Deployment with `kubectl`. Flux sets it back from Git at the next reconcile. Change the file in Git instead.
