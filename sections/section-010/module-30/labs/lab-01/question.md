# Scale A Deployment Automatically Under Load

metrics-server runs in `kube-system`. The namespace `starfleet-169-010-03-01` holds the Deployment `probe` (container `web`, no CPU request) and the Service `probe`. `~/resources/load.yaml` describes a Pod that sends requests to `probe`.

1. Give the container `web` of the Deployment `probe` a CPU request of `20m`.
2. Create the `autoscaling/v2` HorizontalPodAutoscaler `probe` for the Deployment `probe`: 1 to 4 replicas, 50% average CPU utilization.
3. Apply `~/resources/load.yaml` and let the HorizontalPodAutoscaler scale `probe` out to at least 2 ready replicas.

You are done when `astrona submit --watch` shows every check passing. Do not change the replica count of `probe` with `kubectl scale` or by editing the Deployment.
