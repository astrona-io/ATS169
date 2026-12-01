# Summary

Observability is how well you can understand a running system from the data it sends out. Metrics are numbers over time and answer "how much?". Logs are lines of text and answer "what happened?". Traces follow one request through many services and answer "where did the time go?". Prometheus, a CNCF graduated project, scrapes metrics from targets and stores them as time series. OpenTelemetry gives applications one standard API, SDKs and a Collector to create and send all three signals to a store of your choice. Grafana draws dashboards, Jaeger stores traces, and Fluent Bit ships logs.

Containers write their logs to stdout and stderr, and `kubectl logs` reads them from the node through the kubelet. Logs disappear with the pod, so production clusters send them to a central store.

On every node the kubelet measures CPU and memory. metrics-server collects these numbers and serves them as the Metrics API, which the API server forwards through an APIService. `kubectl top` reads that API and shows usage, not requests.

A HorizontalPodAutoscaler (`autoscaling/v2`) sets the replica count of a Deployment from a metric. The HPA controller divides CPU use by the CPU request, compares the result with the target and computes `ceil(current replicas × current / target)`, kept between `minReplicas` and `maxReplicas`. It scales out at once and scales in only after the 5-minute stabilization window.

Key facts to remember:

- Metrics, logs and traces each answer a different question.
- Prometheus stores metrics; OpenTelemetry standardises how signals are created and sent.
- `kubectl top` needs metrics-server and shows only the latest values.
- The HPA needs a CPU request on every container, or its target stays `<unknown>`.
- The VPA changes requests, the Cluster Autoscaler changes nodes, and KEDA scales on events.

<!-- astrona:playground:destroy -->
