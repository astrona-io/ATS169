# Upgrade, Roll Back And Uninstall

A release is not finished when it is installed. A new image comes out, someone wants more replicas, or a change goes wrong and has to be undone. Helm handles each of these as a new revision of the same release. This part changes the `beacon` release from the last part, reads its history, rolls it back and removes it.

## Upgrade a release

`helm upgrade` renders the chart again with new values and applies the result. Upgrade `beacon` to the newer nginx image:

```sh
helm upgrade beacon ~/beacon -n starfleet --reuse-values --set image.tag=1.31.10-alpine
```

```text
Release "beacon" has been upgraded. Happy Helming!
NAME: beacon
LAST DEPLOYED: Tue Dec  1 13:09:15 2026
NAMESPACE: starfleet
STATUS: deployed
REVISION: 2
DESCRIPTION: Upgrade complete
TEST SUITE: None
```

`--reuse-values` keeps the values of the last revision, here `replicaCount: 2`, and adds the new image tag on top. Without it, `helm upgrade` starts again from the chart defaults plus only the values on this command line, and the release would drop back to one replica. The safest habit is a values file you pass with `-f` on every install and upgrade.

The Deployment sees a new pod template, so it starts a rolling update, just as it does after `kubectl apply`. Check the values Helm now uses:

```sh
helm get values beacon -n starfleet
```

```text
USER-SUPPLIED VALUES:
image:
  tag: 1.31.10-alpine
replicaCount: 2
```

`helm upgrade --install` installs the release when it does not exist yet and upgrades it when it does. Scripts and pipelines use it so the same command works the first time and every time after.

## Read the history

Every install, upgrade and rollback adds a revision:

```sh
helm history beacon -n starfleet
```

```text
REVISION	UPDATED                 	STATUS    	CHART       	APP VERSION	DESCRIPTION     
1       	Tue Dec  1 13:09:00 2026	superseded	beacon-1.0.0	1.30.8     	Install complete
2       	Tue Dec  1 13:09:15 2026	deployed  	beacon-1.0.0	1.30.8     	Upgrade complete
```

Only one revision is `deployed` at a time; older ones are `superseded`. `helm get values beacon -n starfleet --revision 1` prints the values of an old revision.

## Where Helm keeps the release

Helm has no server and no database. It stores each revision as a Secret in the namespace of the release, with the type `helm.sh/release.v1`:

```sh
kubectl -n starfleet get secrets -l owner=helm --show-labels
```

```text
NAME                           TYPE                 DATA   AGE   LABELS
sh.helm.release.v1.beacon.v1   helm.sh/release.v1   1      24s   modifiedAt=1796126941,name=beacon,owner=helm,status=superseded,version=1
sh.helm.release.v1.beacon.v2   helm.sh/release.v1   1      9s    modifiedAt=1796126941,name=beacon,owner=helm,status=deployed,version=2
```

The labels repeat what `helm history` shows: the release name, the revision number and its status. Inside, the Secret holds the chart, the values and the rendered manifests, compressed. Anyone who can read Secrets in the namespace can read the values, so do not pass passwords as plain values without thinking about who has that access. Do not edit or delete these Secrets by hand: Helm would lose track of the release.

![Diagram: the history of release beacon as three Secrets; revision 1 install, revision 2 upgrade, revision 3 a rollback that copies revision 1](images/helm-history.svg)

## Roll back

The new image has a problem, and you want the old one back. `helm rollback` takes the release and the revision to go back to:

```sh
helm rollback beacon 1 -n starfleet
helm history beacon -n starfleet
```

```text
Rollback was a success! Happy Helming!
REVISION	UPDATED                 	STATUS    	CHART       	APP VERSION	DESCRIPTION     
1       	Tue Dec  1 13:09:00 2026	superseded	beacon-1.0.0	1.30.8     	Install complete
2       	Tue Dec  1 13:09:15 2026	superseded	beacon-1.0.0	1.30.8     	Upgrade complete
3       	Tue Dec  1 13:09:23 2026	deployed  	beacon-1.0.0	1.30.8     	Rollback to 1   
```

A rollback does not delete revision 2. It writes a new revision 3 with the chart and values of revision 1, so the history always moves forward. Check the image:

```sh
kubectl -n starfleet get deployment beacon -o jsonpath='{.spec.template.spec.containers[0].image}'; echo
```

```text
docker.io/library/nginx:1.30.8-alpine
```

## Uninstall

`helm uninstall` deletes every object the release made, and its history Secrets:

```sh
helm uninstall beacon -n starfleet
kubectl -n starfleet get secrets -l owner=helm
```

```text
release "beacon" uninstalled
No resources found in starfleet namespace.
```

The Deployment, the Service and the pods are gone too. Install `beacon` again before the next part if you want to compare the two tools side by side.

## Common pitfalls

> [!WARNING]
> - `helm upgrade` without `--reuse-values` or `-f` resets every value you do not pass to the chart default. Keep the values of a release in a file.
> - A change made with `kubectl edit` or `kubectl scale` on an object of a release is not in the release. The next `helm upgrade` overwrites it, and `helm get values` never shows it.
> - `helm rollback beacon` without a revision number goes back one revision, which after a rollback may not be the one you expect. Read `helm history` first and name the revision.
