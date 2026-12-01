---
title: Common Mistakes
order: 2
summary: The mistakes that keep a check red in this lab, and how to fix each one.
---

# Common Mistakes

Each mistake below keeps one check red.

## TARGETS shows `<unknown>`

The container `web` has no CPU request, or the new pods are not rolled out yet. Run `kubectl -n starfleet-169-010-03-01 describe hpa probe` and read the condition `ScalingActive`. `missing request for cpu` means step 2 is missing. Right after you create the HPA, `no metrics returned` only means the first metrics have not arrived; wait a minute.

## The request went to the wrong container

`kubectl set resources` without `-c web` changes every container. That works here, but name the container so the command does what you mean.

## The HPA uses the wrong API version or target

The check reads the `autoscaling/v2` fields `metrics[].resource.target.averageUtilization`. Write the manifest as the solution shows, or use `kubectl -n starfleet-169-010-03-01 autoscale deployment probe --min=1 --max=4 --cpu=50%`, which creates the same object.

## `scaled-out` stays red

The Pod `load` is missing or not running. Check `kubectl -n starfleet-169-010-03-01 get pod load`. The HPA needs about a minute of load before it acts.

## You scaled probe by hand

The check needs the scale-out event of the HPA. Let the HPA change the replica count.
