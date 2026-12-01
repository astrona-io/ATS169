# Welcome To The Course

Welcome, and thank you for joining. So far in this track you wrote manifests by hand and applied them with `kubectl apply`. That works for one application on one cluster. This course shows what teams do when there are many applications, many environments and many changes a day: they package the manifests, keep them in Git, let the cluster pull every change, and let metrics decide how many pods run.

This page tells you who the course is for, what you will be able to do, and how the course works. Read it once before you start. It takes about five minutes.

## Who this course is for

This course is for people who know the basics of Kubernetes: pods, Deployments, Services, ConfigMaps and `kubectl apply`. The earlier courses of the Kubernetes Fundamentals track teach all of them. You should also know the basics of Git (commit and push) and of YAML. You do not need to know Helm, Kustomize, Flux or any monitoring tool. The course explains every term the first time it appears.

The course is part of the Kubernetes Fundamentals track of Astrona.io, and it is worth 15% of the track. The track has no exam of its own. It follows the curriculum of the Kubernetes and Cloud Native Associate (KCNA) exam from the Cloud Native Computing Foundation (CNCF) and the Linux Foundation, so it is also a good start if you plan to take that exam later. Each module names the part of the KCNA curriculum it covers.

## What you will be able to do

When you finish, you will be able to:

- Install, change and remove an application with a Helm chart and your own values.
- Change the same base manifests for an environment with a Kustomize overlay.
- Explain what continuous integration, continuous delivery and GitOps are.
- Point Flux at a Git repository, and deliver a change to the cluster with a Git push.
- Name the three signals of observability and the roles of Prometheus and OpenTelemetry.
- Read pod resource use with `kubectl top`, and let a HorizontalPodAutoscaler add pods under load.

## Words you will see

A few words come back on almost every page. The course uses the real terms, because these are the words you meet in the documentation, in the logs and in command output.

- **Chart:** a Helm package: templates for Kubernetes manifests plus default settings.
- **Release:** one installed copy of a chart in a cluster.
- **Values:** the settings you pass to a chart when you install or upgrade it.
- **Overlay:** a Kustomize folder that changes a set of base manifests for one environment.
- **GitOps:** a way of working where Git holds the desired state and an agent in the cluster applies it.
- **Metric:** a number measured over time, such as the CPU use of a pod.
- **Autoscaler:** a controller that changes the number of pods based on metrics.

Each module defines the other terms it needs when they first appear.

## The example application

Every example and lab uses the same small set of names, so you can focus on the tools and not on a new application each time. The workloads have short names: `beacon`, `shuttle`, `relay` and `probe`. Most of them run in a namespace called `starfleet`.

The names have no technical meaning. They are just easy to tell apart in a command or a log line. In a lab, the namespace names get a number at the end, for example `starfleet-169-010-01-01`, so that each lab has its own namespace and labs never get in each other's way.

## How the course is laid out

The course is one section with several modules, and each module covers one topic. A module has four kinds of pages. The landing page lists the goals, what you should know first and the order of the parts. The parts do the real teaching, one idea per part. A graded lab comes right after the part it practises. The summary page closes the module and repeats the key ideas.

Every module comes with a playground. A playground is a private, ungraded practice environment that runs on your machine. Here it is a kind cluster: kind (Kubernetes in Docker) is a tool that runs each Kubernetes node as a container. You use the playground to follow the hands-on steps in the parts. Labs run in their own separate cluster, so you can try things in the playground without any risk to your lab score.

## How to read a page

Each part reads like a short chapter of a book. It opens with the problem it solves, explains how the tool works, and then shows it on the playground. You run each command yourself and compare your output with the output on the page. Names that Kubernetes makes up, such as the random end of a pod name, commit hashes, and ages such as `15s` are different on your screen.

Each part ends with a "Common pitfalls" box. It lists the mistakes people make most often with that topic. Read it carefully, because many problems in real clusters come from exactly these details.

When you reach a lab, try to solve the task on your own first. The task tells you what the result must look like, and the platform checks your cluster when you submit. Open the solution only when you are done or truly stuck.

Ready? The next page shows you how to set up your machine for the course.
