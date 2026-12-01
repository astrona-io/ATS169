# Summary

An application on Kubernetes is a set of manifests, and you need it in more than one place with a few settings changed. Helm and Kustomize are the two common tools for that.

Helm packages manifests as a **chart**: templates, a `Chart.yaml` and default **values** in `values.yaml`. `helm install` renders the templates with your values and applies the result as a **release**, one named install of the chart in a namespace. `helm template` shows the rendered manifests first, and `helm get values` shows the values you passed. `helm upgrade` makes a new revision; `--reuse-values` or a values file keeps the earlier settings. `helm history` lists the revisions, `helm rollback` writes a new revision with the content of an old one, and `helm uninstall` removes the objects and the history. Helm keeps each revision as a Secret of type `helm.sh/release.v1` in the namespace; there is no Helm server in the cluster.

Kustomize is built into `kubectl`. A **base** holds plain manifests and a `kustomization.yaml` that lists them. An **overlay** points at the base and lists changes such as `namespace`, `replicas`, `labels`, `images` or `patches`. `kubectl kustomize` prints the result, and `kubectl apply -k` applies it. The base stays the same for every environment.

Key facts to remember:

- Chart = package; values = settings; release = one install with a history.
- `helm upgrade --install` installs or upgrades with one command.
- A rollback adds a revision; it never deletes history.
- Kustomize: base plus overlay, no templates, applied with `kubectl apply -k`.
- Helm is good for sharing packages; Kustomize is good for small changes to your own manifests.

<!-- astrona:playground:destroy -->
