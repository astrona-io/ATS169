# Helm And Kustomize

An application on Kubernetes is a set of manifests: a Deployment, a Service, often a ConfigMap and more. You need the same set in a test cluster and in production, with a few settings changed, and you want to install, upgrade and remove it as one thing. Copying the files and editing them by hand for each cluster soon goes wrong.

This module introduces the two tools most teams use for this. Helm packages manifests as a chart with settings you pass in, and tracks every install as a release with a history. Kustomize, built into `kubectl`, keeps plain manifests as a base and changes them for each environment with an overlay.

**KCNA link:** Cloud Native Application Delivery — Application Delivery

## What you will learn

After this module, you can:

- explain what a Helm chart, a release and values are;
- install a chart with your own values, and list and inspect the release;
- upgrade a release, read its history, roll it back and uninstall it;
- write a Kustomize overlay that changes a base for one environment, and apply it with `kubectl apply -k`;
- choose between Helm and Kustomize for a job.

## How the module is laid out

**Helm Charts And Releases** writes a small chart and installs it with your own values. **Upgrade, Roll Back And Uninstall** changes the release and walks through its history. **Kustomize Overlays** builds a production overlay on top of a base. The graded lab follows that part and uses both tools.

## Before you start

You should be able to write a Deployment and a Service manifest and apply them with `kubectl apply -f`. You also need Helm on your computer; the page Get Your Machine Ready shows how to install it.

The idea of changing one set of settings per environment, with Helm values or with Kustomize overlays, was first shown in the course [YAML & Config Fundamentals: Config In Practice](https://github.com/astrona-io/ATS163). The YAML syntax the charts and overlays use is in [YAML & Config Fundamentals: YAML Syntax](https://github.com/astrona-io/ATS161). You edit files with `nano`, as in [Linux Fundamentals: Linux And The Shell](https://github.com/astrona-io/ATS148).

## Your playground

Your playground is a kind cluster with one control plane node and one worker node, and an empty namespace `starfleet`. The nginx images the pages use are already loaded on the nodes.

Start your playground now and keep it running while you read:

<!-- astrona:playground -->
