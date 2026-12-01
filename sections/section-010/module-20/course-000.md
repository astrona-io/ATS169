# GitOps With Flux

Installing an application with `helm` or `kubectl apply -k` from your own computer works for one person. In a team, nobody knows who applied what, and the cluster slowly drifts away from the files. Delivery pipelines and GitOps fix this: the files live in Git, and the cluster is changed only through Git.

This module explains how CI/CD pipelines and GitOps deliver an application, and then lets you run Flux, a CNCF graduated GitOps tool. Flux watches a Git repository inside your playground and applies every commit you push.

**KCNA link:** Cloud Native Application Delivery — Application Delivery (GitOps, CI/CD)

## What you will learn

After this module, you can:

- explain what a CI pipeline and a CD pipeline do, and the difference between push and pull delivery;
- name the four principles of GitOps;
- name Flux and Argo CD as the two CNCF GitOps tools;
- write a Flux `GitRepository` and a Flux `Kustomization`, and read their status;
- change an application by pushing a commit, and watch Flux apply it and undo a manual change.

## How the module is laid out

**CI/CD And GitOps** explains pipelines and the ideas behind GitOps, without a cluster. **Flux Sources And Kustomizations** connects Flux to a Git repository and syncs an application. **Change The App Through Git** pushes a change, speeds up a sync and shows how Flux handles drift and mistakes. The graded lab follows that part.

## Before you start

This module needs Git. You clone a repository, commit a change and push it to a remote, as taught in [Git Fundamentals: Working With Others](https://github.com/astrona-io/ATS135). Commits and history come from [Git Fundamentals: Your First Repository](https://github.com/astrona-io/ATS131), and installing Git from [Git Fundamentals: Getting Started](https://github.com/astrona-io/ATS130). The CI part mentions container images and registries, which [Docker Fundamentals: Images and Registries](https://github.com/astrona-io/ATS137) covers.

You should also know what a Kustomize `kustomization.yaml` file is: a file that lists manifests and the changes to make to them. Flux builds the files it finds in Git with Kustomize.

## Your playground

Your playground is a kind cluster with one control plane node and one worker node. Flux is already installed in the namespace `flux-system`. A small Git server, Gitea, runs in the namespace `gitea` and holds the repository `astrona/fleet` with the manifests of the application `relay`. The namespace `starfleet` is empty.

Start your playground now and keep it running while you read:

<!-- astrona:playground -->
