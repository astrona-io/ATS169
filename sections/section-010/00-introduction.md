# Delivering And Running Apps

A real application is more than one manifest. It has a Deployment, a Service, a ConfigMap and more, and it runs in a test cluster and a production cluster with slightly different settings. Changes come every day, and the load on it goes up and down. This section shows the tools that teams use for each of these problems.

The section starts with packaging. Helm bundles the manifests of an application into a chart that you install, upgrade and roll back with one command, and that you configure with values. Kustomize, built into `kubectl`, changes a set of plain base manifests for each environment with an overlay.

Next comes delivery. You learn what continuous integration and continuous delivery are, and how GitOps makes a Git repository the single source of the desired state. Flux, a CNCF graduated project, runs in the cluster, watches the repository and applies every commit.

Last, you look at the running application. Metrics, logs and traces are the three signals of observability, and Prometheus and OpenTelemetry are the CNCF projects that collect them. The metrics server feeds CPU and memory use to `kubectl top` and to the HorizontalPodAutoscaler, which adds and removes pods as the load changes.

## What you will learn

When you finish this section, you will be able to:

- Install, upgrade, roll back and remove a Helm release, and set its values.
- Build and apply a Kustomize overlay that changes base manifests for one environment.
- Explain continuous integration, continuous delivery and the principles of GitOps.
- Connect Flux to a Git repository with a GitRepository and a Kustomization, and deliver a change with `git push`.
- Name metrics, logs and traces, and the roles of Prometheus and OpenTelemetry.
- Read resource use with `kubectl top`, and scale a Deployment automatically with a HorizontalPodAutoscaler.
