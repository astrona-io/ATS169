# Helm Charts And Releases

Your application `beacon` needs a Deployment and a Service. In the test cluster it runs one pod; in production it runs two. With plain manifests you keep two copies of the files and hope they stay in step. Helm solves this with one package and a few settings. This part writes a small chart and installs it into your playground.

## What Helm is

Helm is the package manager for Kubernetes, and a CNCF graduated project. It works with three ideas:

- **Chart:** a folder (or a `.tgz` archive of it) with templates for Kubernetes manifests, default settings and a description of the package.
- **Values:** the settings a chart takes, such as the number of replicas or the image tag. The chart ships defaults in `values.yaml`; you override them when you install.
- **Release:** one installed copy of a chart in a namespace, with a name you choose. Helm numbers each change of a release as a new revision.

Helm runs only on your computer. It renders the templates with the values into ordinary manifests, sends them to the API server like `kubectl apply` does, and stores a record of the release in the cluster. There is no Helm server in the cluster.

![Diagram: a chart's templates and values.yaml plus your values are rendered by the helm command into manifests, which go to the API server; Helm stores each revision of the release as a Secret](images/helm-render.svg)

## Write a chart

Charts from the internet can be large. To see every piece, you write a small one. Make the folders, then create each file with `nano`:

```sh
mkdir -p ~/beacon/templates
nano ~/beacon/Chart.yaml
```

`Chart.yaml` names and versions the chart:

```yaml
apiVersion: v2
name: beacon
description: A small web server that answers on port 80.
type: application
version: 1.0.0
appVersion: "1.30.8"
```

`version` is the version of the chart itself; `appVersion` is the version of the application inside it. Next, `~/beacon/values.yaml` holds the defaults:

```yaml
# Number of beacon pods.
replicaCount: 1

image:
  repository: docker.io/library/nginx
  tag: 1.30.8-alpine

service:
  type: ClusterIP
  port: 80
```

The templates are manifests with placeholders in double curly braces. `.Values` reads a value, `.Release.Name` is the name you give the release, and `.Chart` reads `Chart.yaml`. Create `~/beacon/templates/deployment.yaml`:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}
  labels:
    app: {{ .Release.Name }}
    app.kubernetes.io/managed-by: {{ .Release.Service }}
    helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels:
      app: {{ .Release.Name }}
  template:
    metadata:
      labels:
        app: {{ .Release.Name }}
    spec:
      containers:
      - name: web
        image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
        ports:
        - containerPort: 80
```

And `~/beacon/templates/service.yaml`:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}
  labels:
    app: {{ .Release.Name }}
    app.kubernetes.io/managed-by: {{ .Release.Service }}
spec:
  type: {{ .Values.service.type }}
  selector:
    app: {{ .Release.Name }}
  ports:
  - port: {{ .Values.service.port }}
    targetPort: 80
```

Check the chart for mistakes with `helm lint`:

```sh
helm lint ~/beacon
```

```text
==> Linting /home/you/beacon
[INFO] Chart.yaml: icon is recommended

1 chart(s) linted, 0 chart(s) failed
```

The `INFO` line is only advice. `helm create` makes a much larger starter chart with the same layout; real charts look like that.

## Render before you install

`helm template` renders the chart and prints the manifests without touching the cluster. `--set` overrides one value on the command line:

```sh
helm template beacon ~/beacon --set replicaCount=2
```

```text
---
# Source: beacon/templates/service.yaml
apiVersion: v1
kind: Service
metadata:
  name: beacon
  labels:
    app: beacon
    app.kubernetes.io/managed-by: Helm
spec:
  type: ClusterIP
  selector:
    app: beacon
  ports:
  - port: 80
    targetPort: 80

---
# Source: beacon/templates/deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: beacon
  labels:
    app: beacon
    app.kubernetes.io/managed-by: Helm
    helm.sh/chart: beacon-1.0.0
spec:
  replicas: 2
...
```

The output is shortened at the end. Every placeholder is filled: the release name `beacon`, the replica count 2 from `--set`, and the image from the defaults. This is a good way to see what a chart will do before you install it.

## Install the chart

`helm install` takes the release name, the chart and the namespace:

```sh
helm install beacon ~/beacon -n starfleet --set replicaCount=2
```

```text
NAME: beacon
LAST DEPLOYED: Tue Dec  1 13:09:00 2026
NAMESPACE: starfleet
STATUS: deployed
REVISION: 1
DESCRIPTION: Install complete
TEST SUITE: None
```

List the releases in the namespace, and the objects the release made:

```sh
helm list -n starfleet
kubectl -n starfleet get deployments,services,pods
```

```text
NAME  	NAMESPACE	REVISION	UPDATED                            	STATUS  	CHART       	APP VERSION
beacon	starfleet	1       	2026-12-01 13:09:00.87641 +0100 CET	deployed	beacon-1.0.0	1.30.8
NAME                     READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/beacon   2/2     2            2           8s

NAME             TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)   AGE
service/beacon   ClusterIP   10.96.246.64   <none>        80/TCP    9s

NAME                          READY   STATUS    RESTARTS   AGE
pod/beacon-55c44986f5-48br8   1/1     Running   0          8s
pod/beacon-55c44986f5-8785m   1/1     Running   0          8s
```

`helm get values` shows the values you passed, not the defaults:

```sh
helm get values beacon -n starfleet
```

```text
USER-SUPPLIED VALUES:
replicaCount: 2
```

For more than one or two values, put them in a file and pass it with `-f`, for example `helm install beacon ~/beacon -n starfleet -f prod-values.yaml`. The file keeps the settings of one environment together, and you can commit it to Git.

You now have a running release. The next part changes it, and then rolls the change back.

## Common pitfalls

> [!WARNING]
> - `helm install` fails when a release with the same name already exists in the namespace. Use `helm upgrade` to change it, or `helm upgrade --install` to install or upgrade in one command.
> - Forgetting `-n` installs the release into the namespace of your current context, usually `default`, and `helm list` without `-n` then does not show it where you expect.
> - A typo in a value name, such as `--set replicacount=2`, is silently ignored: the chart never reads it. Check with `helm template` or `helm get values`.
