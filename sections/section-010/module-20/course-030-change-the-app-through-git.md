# Change The App Through Git

With GitOps, Git is the only way in. To change `relay`, you clone the repository, edit a file, commit and push; Flux does the rest. This part runs that loop, makes Flux act at once instead of waiting, and shows what happens when someone changes the cluster by hand.

## Reach the Git server

Gitea runs inside the cluster, so your computer cannot reach it directly. `kubectl port-forward` opens a tunnel from a port on your computer to the Service. Run it in a second terminal and leave it running:

```sh
kubectl -n gitea port-forward svc/gitea 3000:3000
```

```text
Forwarding from 127.0.0.1:3000 -> 3000
Forwarding from [::1]:3000 -> 3000
```

Now `http://localhost:3000` on your computer reaches Gitea. In a real team the Git server is GitHub, GitLab or another server with its own address, and you skip this step.

## Clone, edit, commit, push

Clone the repository as the user `astrona`. The playground guide lists the password; Git asks for it when you push:

```sh
git clone http://astrona@localhost:3000/astrona/fleet.git
cd fleet
git log --oneline
```

```text
Cloning into 'fleet'...
854faf8 Add the relay app
```

Change the replica count of `relay` from 2 to 3 in `apps/deployment.yaml` with `nano`, then check the change:

```sh
nano apps/deployment.yaml
git diff
```

```text
diff --git a/apps/deployment.yaml b/apps/deployment.yaml
index 4525c7b..3a4695c 100644
--- a/apps/deployment.yaml
+++ b/apps/deployment.yaml
@@ -6,7 +6,7 @@ metadata:
   labels:
     app: relay
 spec:
-  replicas: 2
+  replicas: 3
   selector:
     matchLabels:
       app: relay
```

Commit and push, as in the Git course:

```sh
git commit -am 'Scale relay to 3 replicas'
git push
```

```text
[main 2046863] Scale relay to 3 replicas
 1 file changed, 1 insertion(+), 1 deletion(-)
To http://localhost:3000/astrona/fleet.git
   854faf8..2046863  main -> main
```

If Git asks who you are before the commit, set your name and email once with `git config --global user.name` and `git config --global user.email`.

## Watch Flux apply the commit

Within the interval of the `GitRepository`, at most a minute here, source-controller finds the new commit. kustomize-controller notices the new artifact and applies it at once. Watch the revisions change:

```sh
kubectl -n starfleet get gitrepositories,kustomizations
kubectl -n starfleet get deployment relay
```

```text
NAME                                           URL                                                           AGE   READY   STATUS
gitrepository.source.toolkit.fluxcd.io/fleet   http://gitea.gitea.svc.cluster.local:3000/astrona/fleet.git   10s   True    stored artifact for revision 'main@sha1:20468635042136a71d8a73d54902fa0154a6c844'

NAME                                              AGE   READY   STATUS
kustomization.kustomize.toolkit.fluxcd.io/fleet   9s    True    Applied revision: main@sha1:20468635042136a71d8a73d54902fa0154a6c844
NAME    READY   UP-TO-DATE   AVAILABLE   AGE
relay   2/3     3            2           8s
```

Both now name commit `2046863`, the one you pushed, and the third pod is starting.

To skip the wait, ask Flux to act now. Flux controllers watch the annotation `reconcile.fluxcd.io/requestedAt`; a new value starts a reconcile at once:

```sh
kubectl -n starfleet annotate gitrepository fleet reconcile.fluxcd.io/requestedAt="$(date +%s)" --overwrite
```

The `flux` command does the same with `flux reconcile source git fleet -n starfleet`.

![Diagram: the GitOps loop; you push a commit to Gitea, source-controller fetches it, kustomize-controller applies it, the Deployment changes; a manual kubectl scale is undone at the next reconcile](images/gitops-loop.svg)

## Drift is undone

Someone scales `relay` by hand:

```sh
kubectl -n starfleet scale deployment relay --replicas=5
```

The change lasts only until the next reconcile of the `Kustomization`, at most 5 minutes here. Ask for one now and look again:

```sh
kubectl -n starfleet annotate kustomization fleet reconcile.fluxcd.io/requestedAt="$(date +%s)" --overwrite
kubectl -n starfleet get deployment relay
```

```text
NAME    READY   UP-TO-DATE   AVAILABLE   AGE
relay   3/3     3            3           15s
```

Flux put back the 3 replicas from Git. The events of the `Kustomization` say what it changed:

```sh
kubectl -n starfleet get events --field-selector involvedObject.kind=Kustomization -o custom-columns=REASON:.reason,MESSAGE:.message
```

```text
REASON                    MESSAGE
ReconciliationSucceeded   Reconciliation finished in 197.938209ms, next run in 5m0s
Progressing               Deployment/starfleet/relay configured
```

## When the source fails

A `GitRepository` that points at a branch that does not exist never gets ready. Its status says why:

```sh
kubectl -n starfleet get gitrepositories
```

```text
NAME     URL                                                           AGE     READY   STATUS
broken   http://gitea.gitea.svc.cluster.local:3000/astrona/fleet.git   2m4s    False   failed to checkout and determine revision: unable to clone 'http://gitea.gitea.svc.cluster.local:3000/astrona/fleet.git': couldn't find remote ref "refs/heads/master"
```

The repository uses `main`, not `master`. Read the `STATUS` column of the source first, then of the `Kustomization`; `kubectl describe` shows the same messages as conditions. While a source fails, Flux keeps running the last good revision.

To undo a bad change, revert the commit with `git revert` and push. Flux applies the revert like any other commit, and the Git log keeps a record of both.

## Common pitfalls

> [!WARNING]
> - Stop the port-forward with Ctrl+C when you are done; while it runs, the terminal is busy.
> - Pushing to a branch the `GitRepository` does not watch changes nothing in the cluster.
> - Deleting a Flux `Kustomization` with `prune: true` also deletes every object it applied. Set `spec.suspend: true` to pause Flux instead.
