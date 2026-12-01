# Observability And Autoscaling

Your application runs in the cluster. Now you need to know how it behaves: is it busy, is it failing, where does a slow request spend its time? And when it gets busy, Kubernetes can add pods for you.

This module explains the three kinds of signals an application gives off — metrics, logs and traces — and the tools of the Cloud Native Computing Foundation (CNCF) that collect them, Prometheus and OpenTelemetry. Then you read live CPU and memory numbers with `kubectl top` and let a HorizontalPodAutoscaler scale a Deployment under load.

**KCNA link:** Cloud Native Architecture — Observability

## What you will learn

After this module, you can:

- tell metrics, logs and traces apart, and say which question each one answers;
- name Prometheus and OpenTelemetry and their roles, and name Grafana, Jaeger and Fluent Bit;
- read the logs of a pod and a Deployment with `kubectl logs`;
- explain what metrics-server does, and read CPU and memory use with `kubectl top`;
- create a HorizontalPodAutoscaler and watch it scale a Deployment out and back in;
- explain why the HorizontalPodAutoscaler needs CPU requests, and fix one that cannot compute its metric.

## How the module is laid out

**Metrics, Logs And Traces** explains the three signals, the tools that collect them, and the logs Kubernetes keeps for you. **Resource Metrics And kubectl top** shows how metrics-server feeds live numbers to the API server. **Scale With The HPA** puts a HorizontalPodAutoscaler on a Deployment, sends load to it and watches the pod count change. **Fix An HPA That Cannot Scale** reads why an autoscaler shows no value and fixes it. The graded lab follows that part.

## Before you start

`kubectl logs` and `kubectl top` work like two Linux tools you know. Reading and following a log file is taught in [Linux Fundamentals: Text, Pipes And The Environment](https://github.com/astrona-io/ATS151), together with filtering output with `grep` and pipes. Watching which process uses CPU with `top`, and reading system logs with `journalctl`, come from [Linux Fundamentals: Processes And Services](https://github.com/astrona-io/ATS152).

From this track, you need CPU and memory requests on containers, which [Kubernetes Fundamentals: Workloads](https://github.com/astrona-io/ATS167) introduces, and Services, from [Kubernetes Fundamentals: Networking, Configuration And Storage](https://github.com/astrona-io/ATS168).

## Your playground

Your playground is a kind cluster with one control plane node and one worker node. metrics-server runs in the namespace `kube-system`. The namespace `starfleet` holds the Deployment `probe`, a small nginx web server that requests 20 millicores of CPU, and the Service `probe` in front of it.

Start your playground now and keep it running while you read:

<!-- astrona:playground -->
