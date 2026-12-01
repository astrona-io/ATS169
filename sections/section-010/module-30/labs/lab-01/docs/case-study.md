# Starting Environment

metrics-server runs in the namespace `kube-system` and serves the Metrics API. The namespace `starfleet-169-010-03-01` holds:

- the Deployment `probe`, an nginx web server with one replica; its container `web` has no CPU request;
- the Service `probe` in front of it.

The file `~/resources/load.yaml` describes the Pod `load`, which sends requests to the Service `probe` in a loop. `kubectl` is installed in the lab terminal.
