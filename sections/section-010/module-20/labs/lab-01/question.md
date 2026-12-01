# Sync An App From Git With Flux

Flux runs in `flux-system`. The Gitea repository `astrona/fleet` holds the app `relay` in the folder `apps`; inside the cluster it is at `http://gitea.gitea.svc.cluster.local:3000/astrona/fleet.git`. The Gitea user `astrona` has the password `fleet-pass-169`. The namespace `starfleet-169-010-02-01` is empty.

1. Create the `GitRepository` `fleet` in `starfleet-169-010-02-01`. It reads the branch `main` of the repository every minute.
2. Create the `Kustomization` `fleet` in `starfleet-169-010-02-01`. It applies the path `./apps` from the `GitRepository` `fleet` every 5 minutes, with pruning on.
3. Change `relay` to 3 replicas through Git: commit the change to `apps/deployment.yaml` and push it to `main`. Flux must apply that commit.

You are done when `astrona submit --watch` shows every check passing. Do not change `relay` with `kubectl scale`, `kubectl edit` or `kubectl apply`.
