# Summary

A CI pipeline tests the code, builds an image and pushes it to a registry. CD gets the new version into the cluster: either a pipeline pushes it with `kubectl` or `helm`, or an agent in the cluster pulls it from Git. GitOps is the pull way with four principles: the desired state is declarative, versioned and immutable in Git, pulled automatically and continuously reconciled. Flux and Argo CD are the two CNCF graduated GitOps tools.

Flux is a set of controllers in `flux-system`. A `GitRepository` (`source.toolkit.fluxcd.io/v1`) tells source-controller which repository and branch to fetch and how often. A Flux `Kustomization` (`kustomize.toolkit.fluxcd.io/v1`) tells kustomize-controller which source and `path` to build and apply, how often to check the cluster, and with `prune` whether to delete objects removed from Git. Their `READY` and `STATUS` columns show the revision, `main@sha1:<commit>`, or the error.

To change the application, you commit and push to Git. Flux fetches the commit within the source interval and applies it; the annotation `reconcile.fluxcd.io/requestedAt` asks for a reconcile at once. A change made by hand is drift, and Flux undoes it at the next reconcile. A failing source keeps the last good revision running.

Key facts to remember:

- CI builds and tests; CD delivers. GitOps tools do not build images.
- Push delivery runs from outside the cluster; pull delivery runs inside it.
- Git is the single source of truth: change, review and undo through commits.
- `GitRepository` fetches; `Kustomization` applies.
- `lastAppliedRevision` tells you which commit runs.

<!-- astrona:playground:destroy -->
