# This lab's own checks. check.py runs this file in its own globals, so
# wants(), kubectl(), kubectl_result() and get() are available here.
import re

URL = 'http://gitea.gitea.svc.cluster.local:3000/astrona/fleet.git'
GIT = ('-n', 'gitea', 'exec', 'deploy/gitea', '--', 'git', '--git-dir=/var/lib/gitea/git/repositories/astrona/fleet.git')
SOURCE = 'gitrepositories.source.toolkit.fluxcd.io'
SYNC = 'kustomizations.kustomize.toolkit.fluxcd.io'


def is_ready(obj):
    conditions = obj.get('status', {}).get('conditions', [])
    return any(c.get('type') == 'Ready' and c.get('status') == 'True' for c in conditions)


def head():
    return kubectl(*GIT, 'rev-parse', 'main')


def ready(name, replicas=None):
    deployment = get('deployment', name)
    wanted = deployment['spec'].get('replicas', 1)
    if replicas is not None:
        assert wanted == replicas, f'The Deployment {name} must want {replicas} replicas'
    status = deployment.get('status', {})
    assert status.get('readyReplicas', 0) == wanted and status.get('updatedReplicas', 0) == wanted, f'The Deployment {name} is not fully rolled out'
    return deployment


if wants('source-ready'):
    repo = get(SOURCE, 'fleet')
    spec = repo['spec']
    assert spec.get('url') == URL, f'The GitRepository fleet must read {URL}'
    assert spec.get('ref', {}).get('branch') == 'main', 'The GitRepository fleet must follow the branch main'
    assert spec.get('interval') in ('1m', '1m0s', '60s'), 'The GitRepository fleet must fetch every minute'
    assert is_ready(repo), 'The GitRepository fleet is not Ready; read its conditions with kubectl describe'
if wants('synced'):
    sync = get(SYNC, 'fleet')
    ref = sync['spec'].get('sourceRef', {})
    assert (ref.get('kind'), ref.get('name')) == ('GitRepository', 'fleet'), 'The Kustomization fleet must use the GitRepository fleet'
    assert sync['spec'].get('path', '').lstrip('./').rstrip('/') == 'apps', 'The Kustomization fleet must apply the path ./apps'
    assert sync['spec'].get('interval') in ('5m', '5m0s', '300s'), 'The Kustomization fleet must reconcile every 5 minutes'
    assert sync['spec'].get('prune') is True, 'The Kustomization fleet must have pruning on'
    assert is_ready(sync), 'The Kustomization fleet is not Ready; read its conditions with kubectl describe'
    deployment = ready('relay')
    labels = deployment['metadata'].get('labels', {})
    assert labels.get('kustomize.toolkit.fluxcd.io/name') == 'fleet', 'The Deployment relay must be applied by the Kustomization fleet'
if wants('git-change'):
    start = get('configmap', 'fleet-start')['data']['commit']
    commit = head()
    assert commit != start, 'Commit and push a change to the branch main of astrona/fleet'
    manifest = kubectl(*GIT, 'show', 'main:apps/deployment.yaml')
    assert re.search(r'^\s+replicas:\s*3\s*$', manifest, re.M), 'apps/deployment.yaml on main must set replicas: 3'
    revision = f'main@sha1:{commit}'
    repo = get(SOURCE, 'fleet')
    assert repo.get('status', {}).get('artifact', {}).get('revision') == revision, 'The GitRepository fleet has not fetched the newest commit yet'
    sync = get(SYNC, 'fleet')
    assert sync.get('status', {}).get('lastAppliedRevision') == revision, 'The Kustomization fleet has not applied the newest commit yet'
    ready('relay', 3)
