# Resource Metrics And kubectl top

A pod that is slow may simply run out of CPU, and a pod that restarts may run out of memory. Before you look at dashboards, you want a quick answer from the terminal: how much CPU and memory does each node and each pod use right now? Kubernetes gives that answer through the **Metrics API**, and `kubectl top` reads it. This part shows where the numbers come from and how to read them.

## metrics-server and the Metrics API

On every node, the kubelet measures how much CPU and memory each container uses. **metrics-server** is a small cluster add-on that asks every kubelet for these numbers every 15 seconds and keeps only the latest value. It serves them as the Metrics API, `metrics.k8s.io`.

The API server does not hold this data itself. An **APIService** object tells the API server to forward every request for `metrics.k8s.io` to metrics-server. This is called **API aggregation**. `kubectl top` and the HorizontalPodAutoscaler controller both read the Metrics API through the API server.

![Diagram: the kubelet on each node measures container CPU and memory; metrics-server collects these every 15 seconds; the API server forwards requests for metrics.k8s.io to metrics-server through an APIService; kubectl top and the HPA controller read from the API server](images/metrics-pipeline.svg)

A kind cluster has no metrics-server by default. In your playground it is already installed. Check that it runs:

```sh
kubectl -n kube-system get deployment metrics-server
```

```text
NAME             READY   UP-TO-DATE   AVAILABLE   AGE
metrics-server   1/1     1            1           4m14s
```

Then check that the API server forwards the Metrics API to it:

```sh
kubectl get apiservice v1beta1.metrics.k8s.io
```

```text
NAME                     SERVICE                      AVAILABLE   AGE
v1beta1.metrics.k8s.io   kube-system/metrics-server   True        4m14s
```

`AVAILABLE` is `True`, so `kubectl top` works. Right after metrics-server starts, it needs up to a minute to collect its first numbers.

## Read the numbers with kubectl top

Start with the nodes:

```sh
kubectl top nodes
```

```text
NAME                                            CPU(cores)   CPU(%)   MEMORY(bytes)   MEMORY(%)
astro-ats-169-playground-010-03-control-plane   117m         1%       671Mi           3%
astro-ats-169-playground-010-03-worker          64m          1%       712Mi           3%
```

CPU is shown in **millicores**: `1000m` is one CPU core, so `117m` is about a tenth of a core. Memory is shown in mebibytes (`Mi`). The percentages compare the use with what the node can give to pods, so they depend on your computer.

Now the pods of a namespace:

```sh
kubectl top pods -n starfleet
```

```text
NAME                   CPU(cores)   MEMORY(bytes)
probe-888c6cf5-txvvp   0m           5Mi
```

The web server `probe` gets no requests, so it uses almost no CPU. `--containers` splits the numbers by container, which helps when a pod has more than one:

```sh
kubectl top pod -n starfleet --containers
```

```text
POD                    NAME   CPU(cores)   MEMORY(bytes)
probe-888c6cf5-txvvp   web    0m           5Mi
```

`--sort-by=cpu` or `--sort-by=memory` puts the busiest pods first. The output below is shortened to the first five pods:

```sh
kubectl top pods -n kube-system --sort-by=cpu
```

```text
NAME                                                                    CPU(cores)   MEMORY(bytes)
kube-apiserver-astro-ats-169-playground-010-03-control-plane            81m          289Mi
etcd-astro-ats-169-playground-010-03-control-plane                      20m          67Mi
kube-controller-manager-astro-ats-169-playground-010-03-control-plane   10m          65Mi
kube-scheduler-astro-ats-169-playground-010-03-control-plane            6m           23Mi
coredns-7d764666f9-8j88t                                                2m           16Mi
```

## Usage and requests

`kubectl top` shows **usage**: what a container really uses now. A **request** is what the container asks for in its spec. The scheduler uses requests to choose a node; it never looks at usage. Compare the two to see if a request is too high or too low. Read the request of `probe`:

```sh
kubectl -n starfleet get deployment probe -o jsonpath='{.spec.template.spec.containers[0].resources}{"\n"}'
```

```text
{"requests":{"cpu":"20m","memory":"32Mi"}}
```

`probe` requests 20 millicores and uses close to none. That ratio, usage divided by request, is exactly the number the HorizontalPodAutoscaler works with.

metrics-server keeps only the latest values, for the current minute. It is not a monitoring system: for history, graphs and alerts you use Prometheus. You now know where live resource numbers come from and how to read them, which is all the autoscaler needs.

## Common pitfalls

> [!WARNING]
> - `error: Metrics API not available` means metrics-server is missing or not ready. Check its Deployment and the `AVAILABLE` column of the APIService.
> - A new pod shows no numbers for up to a minute. Wait and run `kubectl top` again.
> - `kubectl top` shows usage, not requests or limits. Read the requests from the pod spec.
> - metrics-server keeps no history. Use Prometheus for numbers over time.
