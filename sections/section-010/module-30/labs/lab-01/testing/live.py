# This lab's own checks. check.py runs this file in its own globals, so
# wants(), kubectl(), kubectl_result() and get() are available here.
import json

HPA = 'horizontalpodautoscalers.v2.autoscaling'


def millicores(value):
    value = str(value)
    return int(value[:-1]) if value.endswith('m') else int(float(value) * 1000)


def web(deployment):
    for container in deployment['spec']['template']['spec']['containers']:
        if container['name'] == 'web':
            return container
    raise AssertionError('The Deployment probe must keep its container web')


def rolled_out(deployment, at_least=1):
    wanted = deployment['spec'].get('replicas', 1)
    status = deployment.get('status', {})
    assert status.get('observedGeneration', 0) >= deployment['metadata']['generation'], 'The Deployment probe is still rolling out'
    assert status.get('updatedReplicas', 0) == wanted and status.get('readyReplicas', 0) == wanted, 'The Deployment probe is not fully rolled out'
    assert wanted >= at_least, f'The Deployment probe must run at least {at_least} replicas'


def condition(obj, kind):
    for c in obj.get('status', {}).get('conditions', []):
        if c.get('type') == kind:
            return c
    return {}


if wants('cpu-request'):
    deployment = get('deployment', 'probe')
    cpu = web(deployment).get('resources', {}).get('requests', {}).get('cpu')
    assert cpu is not None, 'The container web of the Deployment probe has no CPU request'
    assert millicores(cpu) == 20, 'The container web must request 20m CPU'
    rolled_out(deployment)
if wants('autoscaler'):
    hpa = get(HPA, 'probe')
    spec = hpa['spec']
    ref = spec.get('scaleTargetRef', {})
    assert (ref.get('kind'), ref.get('name')) == ('Deployment', 'probe'), 'The HorizontalPodAutoscaler probe must scale the Deployment probe'
    assert spec.get('minReplicas', 1) == 1 and spec.get('maxReplicas') == 4, 'The HorizontalPodAutoscaler probe must keep probe between 1 and 4 replicas'
    targets = [m['resource']['target'] for m in spec.get('metrics', [])
               if m.get('type') == 'Resource' and m.get('resource', {}).get('name') == 'cpu']
    assert any(t.get('type') == 'Utilization' and t.get('averageUtilization') == 50 for t in targets), \
        'The HorizontalPodAutoscaler probe must target 50% average CPU utilization'
    active = condition(hpa, 'ScalingActive')
    assert active.get('status') == 'True', 'The HorizontalPodAutoscaler probe cannot compute its metric: ' + active.get('message', 'no status yet')
if wants('scaled-out'):
    hpa = get(HPA, 'probe')
    assert hpa.get('status', {}).get('currentReplicas', 0) >= 2, 'The HorizontalPodAutoscaler probe has not scaled probe out yet'
    rolled_out(get('deployment', 'probe'), at_least=2)
    events = json.loads(kubectl('-n', NAMESPACE, 'get', 'events', '--field-selector',
                                'involvedObject.kind=HorizontalPodAutoscaler,involvedObject.name=probe,reason=SuccessfulRescale', '-o', 'json'))
    assert any('above target' in e.get('message', '') for e in events.get('items', [])), \
        'The HorizontalPodAutoscaler probe has recorded no scale-out event'
