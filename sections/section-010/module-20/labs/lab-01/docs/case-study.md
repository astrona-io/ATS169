# Starting Environment

Flux v2.10.1 runs in the namespace `flux-system`. Gitea runs in the namespace `gitea` and holds the public repository `astrona/fleet`:

- Inside the cluster the repository is at `http://gitea.gitea.svc.cluster.local:3000/astrona/fleet.git`.
- Its folder `apps` holds the Deployment `relay` (2 replicas) and the Service `relay`, both for the namespace `starfleet-169-010-02-01`.
- The Gitea user `astrona` has the password `fleet-pass-169` and may push to the repository.

The namespace `starfleet-169-010-02-01` is empty. `kubectl` and `git` are installed in the lab terminal. The Flux CLI is not.
