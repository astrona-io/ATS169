# CI/CD And GitOps

Before you run a GitOps tool, it helps to see where it fits. An application goes from a commit to a running pod in two halves: one half builds and tests it, the other half delivers it to a cluster. This part explains both halves, two ways to deliver, and the principles of GitOps. It needs no cluster.

## Continuous integration

**Continuous integration (CI)** means every change is merged often and checked by a machine. A CI pipeline runs on every push or pull request. A typical one for a container app:

1. checks out the code;
2. runs the tests;
3. builds a container image;
4. pushes the image to a registry, tagged with a version or the commit hash.

The result of CI is an image in a registry, such as `registry.example.com/relay:1.4.2`. GitHub Actions, GitLab CI, Jenkins and Tekton are common CI systems. CI does not touch the cluster.

## Continuous delivery and deployment

**Continuous delivery (CD)** takes the tested image and gets it running. The manifests change to name the new image tag, and the change reaches the cluster. *Continuous delivery* keeps a human approval before production; *continuous deployment* goes all the way without one. Both are written CD.

There are two ways to get a change into the cluster:

- **Push:** the pipeline runs `kubectl apply` or `helm upgrade` against the cluster. The pipeline needs credentials for every cluster, and nothing notices if someone changes the cluster by hand afterwards.
- **Pull:** an agent inside the cluster watches a Git repository and applies what it finds. The cluster pulls; no outside system holds its credentials. The agent keeps checking, so a change made by hand is undone.

![Diagram: CI builds and pushes an image; in push delivery the pipeline runs kubectl apply against the cluster; in pull delivery a GitOps agent in the cluster reads the Git repository and applies it](images/push-and-pull.svg)

## GitOps

**GitOps** is pull delivery with a set of rules. The OpenGitOps project of the CNCF writes it as four principles:

1. **Declarative:** the desired state of the system is described, not scripted. Kubernetes manifests already are.
2. **Versioned and immutable:** the desired state is stored in a way that keeps every version and never changes an old one. Git does this with commits.
3. **Pulled automatically:** software agents fetch the desired state from the source on their own.
4. **Continuously reconciled:** the agents keep comparing the real state with the desired state and close any gap.

You know principle 4 from controllers: a GitOps agent is a controller whose desired state lives in Git. The result is that Git becomes the single source of truth. To change the cluster, you change Git; to see who changed what, you read the Git log; to undo a change, you revert a commit.

## Flux and Argo CD

Two CNCF graduated projects implement GitOps for Kubernetes:

- **Flux** is a set of controllers. You describe what to watch and what to apply with Kubernetes objects such as `GitRepository` and `Kustomization`, and manage it all with `kubectl` or the `flux` command.
- **Argo CD** adds a web interface on top: you see each application, its sync state and its differences from Git in a browser. Its main object is the `Application`.

Both pull from Git, both apply plain manifests, Kustomize overlays and Helm charts, and both correct drift. This course uses Flux because it needs nothing but `kubectl` to try. With both, the CI pipeline only has to change the image tag in Git, often through a pull request, and the GitOps agent does the rest.

## Common pitfalls

> [!WARNING]
> - GitOps is not a CI tool. Flux and Argo CD do not build or test images; your CI pipeline still does.
> - With GitOps, a quick fix with `kubectl edit` or `kubectl scale` does not last: the agent puts back what Git says. Fix it in Git.
> - Secrets do not belong in Git as plain text. Teams encrypt them first, for example with Sealed Secrets or SOPS, or keep them in an external store.
