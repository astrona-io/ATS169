# Playground Guide: Observe And Autoscale An App

This playground is a kind cluster with one control plane node and one worker node.

- metrics-server runs in the namespace `kube-system` and serves the Metrics API `metrics.k8s.io`.
- The namespace `starfleet` holds the Deployment `probe`, an nginx web server with one replica that requests 20 millicores of CPU, and the Service `probe` in front of it.

## Connect to the playground

The terminal of the browser workspace is already connected. To work from a shell on your own computer instead, select the playground's kubeconfig and check the context:

```sh
export KUBECONFIG="$(astrona kubeconfig ats-169-playground-010-03)"
test "$(kubectl config current-context)" = "kind-astro-ats-169-playground-010-03" || exit 1
```

## Read logs

```sh
kubectl -n starfleet run curl --image=docker.io/curlimages/curl:8.22.0 --restart=Never --rm -i --quiet -- curl -s -o /dev/null -w "%{http_code}\n" http://probe/
kubectl -n starfleet logs deploy/probe --tail=4
kubectl -n starfleet logs -l app=probe --prefix --tail=2
```

## Read resource metrics

```sh
kubectl -n kube-system get deployment metrics-server
kubectl get apiservice v1beta1.metrics.k8s.io
kubectl top nodes
kubectl top pods -n starfleet --containers
```

## Scale with a HorizontalPodAutoscaler

Write `probe-hpa.yaml` and `load.yaml` as the page Scale With The HPA shows, then:

```sh
kubectl apply -f probe-hpa.yaml
kubectl -n starfleet get hpa
kubectl apply -f load.yaml
kubectl -n starfleet get hpa probe --watch
kubectl -n starfleet describe hpa probe
```

## Clean up

```sh
kubectl -n starfleet delete pod load
kubectl -n starfleet delete hpa probe
kubectl -n starfleet scale deployment probe --replicas=1
```

The summary page of the module removes the playground.
