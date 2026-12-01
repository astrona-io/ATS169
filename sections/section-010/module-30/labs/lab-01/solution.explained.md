---
title: Why Each Step Works
order: 1
summary: How metrics-server, the CPU request and the HorizontalPodAutoscaler controller work together, and what each check reads.
---

# Why Each Step Works

This page explains what each step of the solution changes in the cluster. Read it after you finished the lab, or when a check stays red and you want to know why.

## The CPU request

The HorizontalPodAutoscaler (HPA) controller in kube-controller-manager works with **utilization**: the CPU use of a pod divided by its CPU request. A container without a request gives no percentage, so the HPA cannot act. `kubectl set resources` changes the pod template; the Deployment controller then rolls out new pods. The `cpu-request` check reads the request of the container `web` and the rollout status.

## The HorizontalPodAutoscaler

Every 15 seconds the HPA controller reads the CPU use of every pod of `probe` from the Metrics API that metrics-server serves. It computes `ceil(current replicas × current utilization / 50)` and keeps the result between 1 and 4. The `autoscaler` check reads the target, the limits and the metric, and the condition `ScalingActive`. That condition is `True` only when the controller can compute the metric, which needs both metrics-server and the request.

## The load

The Pod `load` sends requests to the Service `probe` without a pause. The nginx container uses far more than 10 millicores, which is 50% of its request, so the controller asks for more replicas and writes the new count into the Deployment. It records each change as a `SuccessfulRescale` event. The `scaled-out` check reads the HPA status, the ready replicas and that event, so a manual `kubectl scale` never passes it.
