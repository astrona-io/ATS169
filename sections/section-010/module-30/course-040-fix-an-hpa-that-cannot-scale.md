# Fix An HPA That Cannot Scale

An HPA that cannot compute its metric does nothing, and it does not fail loudly: the Deployment keeps its replica count, and only the status of the HPA tells you why. The most common cause is a container without a CPU request. A HorizontalPodAutoscaler (HPA) works with **utilization**, the CPU use of a pod divided by its CPU request, so a pod without a request gives no percentage. This part breaks an HPA on purpose, reads the reason and fixes it.

## Create an HPA without a request

Create a Deployment whose container has no request. `kubectl create deployment` names the container after the image, here `nginx`:

```sh
kubectl -n starfleet create deployment bare --image=docker.io/library/nginx:1.30.8-alpine
```

Give it an HPA with the quick imperative command. It creates the same `autoscaling/v2` object as a manifest would:

```sh
kubectl -n starfleet autoscale deployment bare --min=1 --max=4 --cpu=50%
```

After half a minute the target stays unknown:

```sh
kubectl -n starfleet get hpa bare
```

```text
NAME   REFERENCE         TARGETS              MINPODS   MAXPODS   REPLICAS   AGE
bare   Deployment/bare   cpu: <unknown>/50%   1         4         1          32s
```

## Read the reason

The HPA controller in kube-controller-manager writes the reason into the conditions of the HPA. `kubectl describe` shows them; the output is shortened to the conditions:

```sh
kubectl -n starfleet describe hpa bare
```

```text
Conditions:
  Type           Status  Reason                   Message
  ----           ------  ------                   -------
  AbleToScale    True    SucceededGetScale        the HPA controller was able to get the target's current scale
  ScalingActive  False   FailedGetResourceMetric  the HPA was unable to compute the replica count: failed to get cpu utilization: missing request for cpu in container nginx of Pod bare-5b57f499b-gknsg
```

`AbleToScale` is `True`: the controller can read and change the replica count of the Deployment. `ScalingActive` is `False`, and the message names the container and the pod without a request. Right after you create an HPA, the message can also say `no metrics returned from resource metrics API`. That only means metrics-server has no numbers for the new pods yet.

## Add the request

Give the container a CPU request. `-c nginx` names the container. The Deployment controller rolls out new pods with the request:

```sh
kubectl -n starfleet set resources deployment bare -c nginx --requests=cpu=20m
```

```text
deployment.apps/bare resource requirements updated
```

After a minute the HPA shows a number:

```sh
kubectl -n starfleet get hpa bare
```

```text
NAME   REFERENCE         TARGETS       MINPODS   MAXPODS   REPLICAS   AGE
bare   Deployment/bare   cpu: 0%/50%   1         4         1          77s
```

Clean up the HPA and the extra Deployment:

```sh
kubectl -n starfleet delete hpa bare
```

```sh
kubectl -n starfleet delete deployment bare
```

An HPA that shows `<unknown>` almost always lacks a request or metrics. You now read the conditions of an HPA to find the reason, and you fix a missing request without recreating anything.

## Common pitfalls

> [!WARNING]
> - No CPU request, no scaling: `TARGETS` shows `<unknown>` and `ScalingActive` is `False`.
> - A request on only one of several containers is not enough. Every container of the pod needs a CPU request.
> - `no metrics returned` right after a change is normal. Wait a minute before you look for another cause.
