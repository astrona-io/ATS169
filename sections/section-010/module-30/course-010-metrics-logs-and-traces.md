# Metrics, Logs And Traces

An application in a cluster runs as many pods on many nodes. When something goes wrong, you cannot log in to one machine and look around. You need the application and the cluster to send out data that tells you what happens. **Observability** is how well you can understand the inside of a system from the data it sends out. This part explains the three kinds of data, the tools that collect them, and the logs that Kubernetes keeps for you.

## Three kinds of signals

Each kind of signal answers a different question.

- **Metrics** are numbers measured over time, such as CPU use, memory use, requests per second or the number of errors. A metric answers "how much?" and "is it getting worse?". Metrics are small, so you can keep them for weeks and draw graphs and alerts from them.
- **Logs** are lines of text that a program writes when something happens, such as one line for every request or an error message. A log answers "what exactly happened, and when?".
- **Traces** follow one request through every service it passes. A trace is made of **spans**: one span for each step, with its start time and how long it took. A trace answers "where did this slow request spend its time?".

You usually start with a metric that shows a problem, read the logs of the pods involved, and use a trace when a request crosses many services.

![Diagram: the application sends metrics to Prometheus, logs to a log store through Fluent Bit, and traces to Jaeger; the OpenTelemetry SDK and Collector carry all three signals; Grafana shows the stored data](images/three-signals.svg)

## Prometheus and OpenTelemetry

**Prometheus** is a CNCF graduated project that collects and stores metrics. It **scrapes** each target: it sends an HTTP request to an address such as `/metrics` every few seconds and stores the numbers it gets back as **time series** (one value per point in time, with labels such as `pod` and `namespace`). You query them with its query language, PromQL, and its Alertmanager sends an alert when a rule matches. Many Kubernetes components already serve metrics in the Prometheus format.

**OpenTelemetry** (OTel) is a CNCF project that defines one standard way to create and send metrics, logs and traces. It gives you an API and SDKs (software development kits) for many programming languages, so the application records its signals in one format. The **OpenTelemetry Collector** receives these signals, changes them if needed, and sends them on to the tool that stores them. OpenTelemetry does not store data itself; it makes the application independent of the storage tool.

Three more tools appear often beside them. **Grafana** draws dashboards from Prometheus and other data sources. **Jaeger**, a CNCF graduated project, stores and shows traces. **Fluent Bit** and **Fluentd**, also CNCF graduated, read log files on every node and send them to a log store.

Observability data also helps with **cost**. CPU and memory metrics show which workloads request much more than they use, and you can lower those requests so the cluster needs fewer nodes.

## Logs in Kubernetes

A container should write its logs to standard output (stdout) and standard error (stderr), not to a file inside the container. The container runtime saves that output in a file on the node, and the kubelet serves it to the API server when you ask. `kubectl logs` reads it.

The playground has the Deployment `probe`, an nginx web server. Send it a few requests from a short-lived pod. `--rm -i` waits for the pod and deletes it afterwards:

```sh
kubectl -n starfleet run curl --image=docker.io/curlimages/curl:8.22.0 --restart=Never --rm -i --quiet -- sh -c 'for i in 1 2 3; do curl -s -o /dev/null -w "%{http_code}\n" http://probe/; done; curl -s -o /dev/null http://probe/missing'
```

```text
200
200
200
```

Read the last four lines of the log of `probe`. `deploy/probe` makes `kubectl` pick one pod of the Deployment:

```sh
kubectl -n starfleet logs deploy/probe --tail=4
```

```text
10.244.1.42 - - [01/Dec/2026:12:27:02 +0000] "GET / HTTP/1.1" 200 896 "-" "curl/8.22.0" "-"
10.244.1.42 - - [01/Dec/2026:12:27:02 +0000] "GET / HTTP/1.1" 200 896 "-" "curl/8.22.0" "-"
2026/12/01 12:27:02 [error] 41#41: *4 open() "/usr/share/nginx/html/missing" failed (2: No such file or directory), client: 10.244.1.42, server: localhost, request: "GET /missing HTTP/1.1", host: "probe"
10.244.1.42 - - [01/Dec/2026:12:27:02 +0000] "GET /missing HTTP/1.1" 404 153 "-" "curl/8.22.0" "-"
```

nginx writes one access line for each request, and an error line for the missing file. The IP addresses and times on your screen differ.

When a Deployment has several pods, read all of them by label. `--prefix` puts the name of the pod and container in front of each line:

```sh
kubectl -n starfleet logs -l app=probe --prefix --tail=2
```

```text
[pod/probe-888c6cf5-txvvp/web] 2026/12/01 12:27:02 [error] 41#41: *4 open() "/usr/share/nginx/html/missing" failed (2: No such file or directory), client: 10.244.1.42, server: localhost, request: "GET /missing HTTP/1.1", host: "probe"
[pod/probe-888c6cf5-txvvp/web] 10.244.1.42 - - [01/Dec/2026:12:27:02 +0000] "GET /missing HTTP/1.1" 404 153 "-" "curl/8.22.0" "-"
```

Two more options are worth knowing. `-f` follows the log and prints new lines as they come, until you press Ctrl+C. `--previous` shows the log of the last container that crashed and was restarted, which is often where the error is.

`kubectl logs` only reaches logs that are still on the node. When a pod is deleted, its logs go with it. That is why a cluster in production sends logs to a central store with a tool such as Fluent Bit.

You now know the three signals, the job of Prometheus and OpenTelemetry, and how to read the logs Kubernetes keeps. The next step is the one metric source that Kubernetes itself uses: live CPU and memory numbers.

## Common pitfalls

> [!WARNING]
> - An application that writes its logs only to a file inside the container shows nothing in `kubectl logs`. Write to stdout and stderr.
> - `kubectl logs` shows one pod. Use `-l <label>` with `--prefix` to read every pod of a Deployment.
> - OpenTelemetry collects and sends signals; it is not a database. You still need a store such as Prometheus or Jaeger.
> - Logs of a deleted pod are gone. Without a central log store you cannot read them later.
