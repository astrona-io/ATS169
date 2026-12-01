# Starting Environment

The namespace `starfleet-169-010-01-01` is empty.

The lab terminal has two folders under `~/resources`:

- `~/resources/charts/beacon` is a Helm chart. Its values are `replicaCount` (default 1), `image.repository` (`docker.io/library/nginx`), `image.tag` (default `1.30.8-alpine`) and `service.port`. It makes a Deployment and a Service named after the release.
- `~/resources/shuttle/base` is a Kustomize base with the Deployment `shuttle` (one replica, no namespace) and the Service `shuttle`. The folder `~/resources/shuttle/overlays/prod` exists and is empty.

Helm 4 and `kubectl` are installed.
