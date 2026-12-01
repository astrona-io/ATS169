# This lab's own checks. check.py runs this file in its own globals, so
# wants(), kubectl(), kubectl_result() and get() are available here.
import base64
import gzip
import json

LAST_APPLIED = 'kubectl.kubernetes.io/last-applied-configuration'


def releases():
    """Every stored revision of the Helm release beacon, decoded, by number."""
    items = json.loads(kubectl('-n', NAMESPACE, 'get', 'secrets', '-l', 'owner=helm,name=beacon', '-o', 'json'))['items']
    found = {}
    for item in items:
        if item.get('type') != 'helm.sh/release.v1':
            continue
        raw = base64.b64decode(base64.b64decode(item['data']['release']))
        if raw[:2] == b'\x1f\x8b':
            raw = gzip.decompress(raw)
        release = json.loads(raw)
        found[release['version']] = release
    return found


def deployed(found):
    current = [release for release in found.values() if release['info']['status'] == 'deployed']
    assert len(current) == 1, 'The release beacon has no deployed revision'
    return current[0]


def ready(name, replicas):
    deployment = get('deployment', name)
    status = deployment.get('status', {})
    assert deployment['spec'].get('replicas') == replicas, f'The Deployment {name} must want {replicas} replicas'
    assert status.get('readyReplicas', 0) == replicas and status.get('updatedReplicas', 0) == replicas, f'The Deployment {name} is not fully rolled out'
    return deployment


if wants('helm-install'):
    found = releases()
    assert 1 in found, 'Install the chart ~/resources/charts/beacon as the release beacon in this namespace'
    first = found[1]
    assert first['chart']['metadata']['name'] == 'beacon', 'The release beacon must use the chart beacon'
    assert first['config'].get('replicaCount') == 2, 'Install the release with the value replicaCount=2'
    labels = get('deployment', 'beacon')['metadata'].get('labels', {})
    assert labels.get('app.kubernetes.io/managed-by') == 'Helm', 'The Deployment beacon must come from the Helm release'
if wants('helm-upgrade'):
    found = releases()
    current = deployed(found)
    assert current['version'] >= 2, 'Upgrade the release beacon; it is still at revision 1'
    values = current['config']
    assert values.get('image', {}).get('tag') == '1.31.10-alpine', 'The deployed revision must set image.tag=1.31.10-alpine'
    assert values.get('replicaCount') == 2, 'The deployed revision lost replicaCount=2; keep the earlier values'
    deployment = ready('beacon', 2)
    image = deployment['spec']['template']['spec']['containers'][0]['image']
    assert image.endswith(':1.31.10-alpine'), 'The Deployment beacon does not run the image tag 1.31.10-alpine'
if wants('kustomize-overlay'):
    deployment = get('deployment', 'shuttle')
    applied = deployment['metadata'].get('annotations', {}).get(LAST_APPLIED)
    assert applied, 'Apply the overlay with kubectl apply -k'
    assert json.loads(applied).get('spec', {}).get('replicas') == 3, 'The applied overlay must set 3 replicas'
    service = get('service', 'shuttle')
    assert service['metadata'].get('labels', {}).get('env') == 'prod', 'The Service shuttle must carry the label env=prod from the overlay'
