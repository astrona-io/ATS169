# Scale A Deployment Automatically Under Load — Solution

You solve this lab with `kubectl` and `nano`. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check passes as you finish its task.

## Step 1: look at the starting state

```sh
kubectl get apiservice v1beta1.metrics.k8s.io
kubectl top pods -n starfleet-169-010-03-01
kubectl -n starfleet-169-010-03-01 get deployment probe -o jsonpath='{.spec.template.spec.containers[0].resources}{"\n"}'
```

The APIService shows `AVAILABLE` `True`, so the Metrics API works. The last command prints `{}`: the container `web` has no requests.

## Step 2: add the CPU request (check `cpu-request`)

```sh
kubectl -n starfleet-169-010-03-01 set resources deployment probe -c web --requests=cpu=20m
kubectl -n starfleet-169-010-03-01 rollout status deployment/probe
```

The Deployment controller replaces the pod with one that requests 20 millicores.

## Step 3: create the HorizontalPodAutoscaler (check `autoscaler`)

```sh
nano ~/probe-hpa.yaml
```

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: probe
  namespace: starfleet-169-010-03-01
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: probe
  minReplicas: 1
  maxReplicas: 4
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 50
```

Save with Ctrl+O and Enter, and leave with Ctrl+X. Apply it, wait half a minute and look at it:

```sh
kubectl apply -f ~/probe-hpa.yaml
kubectl -n starfleet-169-010-03-01 get hpa probe
```

`TARGETS` shows `cpu: 0%/50%`. If it shows `<unknown>`, wait for the first metrics and run the command again.

## Step 4: send load (check `scaled-out`)

```sh
kubectl apply -f ~/resources/load.yaml
kubectl -n starfleet-169-010-03-01 get hpa probe --watch
```

Within one or two minutes the utilization climbs far above 50% and `REPLICAS` changes to 4. Press Ctrl+C, then read the event:

```sh
kubectl -n starfleet-169-010-03-01 describe hpa probe
```

The events end with `SuccessfulRescale` and `New size: 4; reason: cpu resource utilization (percentage of request) above target`.

## Step 5: submit

```sh
astrona submit --watch
astrona submit
```

Every check passes. Keep the Pod `load` running until you have submitted.

## Common pitfalls

> [!WARNING]
> - The HorizontalPodAutoscaler needs the CPU request. Without it, `TARGETS` stays `<unknown>` and the check `autoscaler` fails.
> - `kubectl scale` does not pass the check `scaled-out`: the check needs the scale-out event of the HorizontalPodAutoscaler.
> - Deleting the Pod `load` too early lets the HorizontalPodAutoscaler scale back to 1 after 5 minutes.
