# Scale With The HPA

The traffic of an application changes during the day. With a fixed number of replicas, you either pay for pods that do nothing at night or run out of pods at the busiest hour. A **HorizontalPodAutoscaler** (HPA) is an object that changes the replica count of a Deployment for you, based on a metric such as CPU use. "Horizontal" means it adds or removes pods; it does not make one pod bigger. This part puts an HPA on `probe`, sends load to it and watches it scale.

## How the HPA decides

The HPA controller runs inside kube-controller-manager. Every 15 seconds it reads the CPU use of every pod of the target from the Metrics API. It divides the use by the CPU **request** of the pod, which gives the **utilization** in percent. Then it compares the average with the target you set and computes:

```text
desired replicas = ceil( current replicas × current utilization / target utilization )
```

`ceil` rounds up to the next whole number. For example, one pod at 205% with a target of 50% gives `ceil(1 × 205 / 50) = 5`. The HPA never goes below `minReplicas` or above `maxReplicas`, so with a maximum of 4 it sets 4. Then it writes the new count into the `replicas` field of the Deployment, and the Deployment controller creates the pods.

![Diagram: the HPA controller reads pod CPU from the Metrics API every 15 seconds, divides it by the CPU request, compares it with the target and writes a new replica count to the Deployment probe, which creates or deletes pods](images/hpa-loop.svg)

Because utilization is use divided by request, **the HPA needs a CPU request on every container**. Without one, it cannot compute a percentage and does nothing.

## Create the HPA

Open `probe-hpa.yaml` in `nano` and add this:

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: probe
  namespace: starfleet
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

`scaleTargetRef` names the Deployment to scale. The metric asks for an average CPU utilization of 50% of the request. Apply it:

```sh
kubectl apply -f probe-hpa.yaml
```

```text
horizontalpodautoscaler.autoscaling/probe created
```

The command `kubectl -n starfleet autoscale deployment probe --min=1 --max=4 --cpu=50%` creates the same object. Add `--dry-run=client -o yaml` to print it as a manifest instead.

Wait about 30 seconds for the first metrics, then look at the HPA:

```sh
kubectl -n starfleet get hpa
```

```text
NAME    REFERENCE          TARGETS       MINPODS   MAXPODS   REPLICAS   AGE
probe   Deployment/probe   cpu: 0%/50%   1         4         1          16s
```

`TARGETS` shows the current utilization and the target. `probe` is idle, so it uses 0% of its request, and one replica is enough.

## Send load and watch it scale

To make `probe` busy, run a pod that sends requests to it in a loop. Open `load.yaml` in `nano` and add this:

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: load
  namespace: starfleet
  labels:
    app: load
spec:
  containers:
  - name: load
    image: docker.io/library/busybox:1.37.0
    command: ["/bin/sh", "-c", "while true; do wget -q -O /dev/null http://probe; done"]
```

```sh
kubectl apply -f load.yaml
```

```text
pod/load created
```

Watch the HPA. `--watch` prints a new line each time the object changes; press Ctrl+C to stop:

```sh
kubectl -n starfleet get hpa probe --watch
```

These lines come from one run and are shortened. It takes about a minute until the new numbers arrive:

```text
NAME    REFERENCE          TARGETS         MINPODS   MAXPODS   REPLICAS   AGE
probe   Deployment/probe   cpu: 0%/50%     1         4         1          22s
probe   Deployment/probe   cpu: 5%/50%     1         4         1          47s
probe   Deployment/probe   cpu: 205%/50%   1         4         1          63s
probe   Deployment/probe   cpu: 200%/50%   1         4         4          93s
```

At 205% the HPA computed 5 replicas and set the maximum, 4. The Deployment shows the new count:

```sh
kubectl -n starfleet get deployment probe
```

```text
NAME    READY   UP-TO-DATE   AVAILABLE   AGE
probe   4/4     4            4           2m7s
```

The HPA records each change as an event. Read the end of `kubectl describe`:

```sh
kubectl -n starfleet describe hpa probe
```

```text
Events:
  Type    Reason             Age   From                       Message
  ----    ------             ----  ----                       -------
  Normal  SuccessfulRescale  33s   horizontal-pod-autoscaler  New size: 4; reason: cpu resource utilization (percentage of request) above target
```

The output above is shortened to the events.

## Stop the load and scale back in

Delete the load pod:

```sh
kubectl -n starfleet delete pod load
```

The utilization drops at once, but the HPA waits before it removes pods. It keeps the highest replica count it computed in the last 5 minutes, the **scale-down stabilization window**. This stops the pod count from jumping up and down when the load changes quickly. After about 5 minutes the HPA scales `probe` back to one replica. Run `kubectl -n starfleet describe hpa probe` again, and the events show both changes:

```text
Events:
  Type    Reason             Age    From                       Message
  ----    ------             ----   ----                       -------
  Normal  SuccessfulRescale  6m50s  horizontal-pod-autoscaler  New size: 4; reason: cpu resource utilization (percentage of request) above target
  Normal  SuccessfulRescale  19s    horizontal-pod-autoscaler  New size: 1; reason: All metrics below target
```

Remove the HPA when you are done. Deleting an HPA leaves the Deployment at its current replica count:

```sh
kubectl -n starfleet delete hpa probe
```

## Other autoscalers

The HPA is one of several. The **VerticalPodAutoscaler** (VPA) changes the CPU and memory requests of pods instead of their number. The **Cluster Autoscaler** adds or removes nodes when pods cannot be scheduled or nodes stay empty. **KEDA**, a CNCF graduated project, scales on events such as the length of a message queue, and can scale a workload down to zero pods.

You can now let Kubernetes choose the replica count from live CPU use and read why it scaled. An HPA only works when it can compute a percentage, and that is what goes wrong most often.

## Common pitfalls

> [!WARNING]
> - Do not run `kubectl scale` on a Deployment that has an HPA. The HPA overwrites the replica count at its next run.
> - Scaling in is slow on purpose. Wait the 5-minute stabilization window before you decide the HPA does not work.
> - The HPA needs the Metrics API. Without metrics-server, every target stays `<unknown>`.
