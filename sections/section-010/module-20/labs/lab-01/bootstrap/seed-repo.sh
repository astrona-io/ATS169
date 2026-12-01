# Runs inside the Gitea pod: creates the repository astrona/fleet and pushes the app relay.
set -eu
auth='astrona:fleet-pass-169'
curl -sf -u "$auth" -H 'Content-Type: application/json' -d '{"name":"fleet","default_branch":"main","private":false}' http://localhost:3000/api/v1/user/repos >/dev/null
work=$(mktemp -d)
cd "$work"
git init -q -b main
mkdir apps
cat > apps/deployment.yaml <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: relay
  namespace: starfleet-169-010-02-01
  labels:
    app: relay
spec:
  replicas: 2
  selector:
    matchLabels:
      app: relay
  template:
    metadata:
      labels:
        app: relay
    spec:
      containers:
      - name: web
        image: docker.io/library/nginx:1.30.8-alpine
        ports:
        - containerPort: 80
YAML
cat > apps/service.yaml <<'YAML'
apiVersion: v1
kind: Service
metadata:
  name: relay
  namespace: starfleet-169-010-02-01
  labels:
    app: relay
spec:
  selector:
    app: relay
  ports:
  - port: 80
    targetPort: 80
YAML
git add .
git -c user.name=Astrona -c user.email=astrona@example.com commit -q -m 'Add the relay app'
git push -q "http://$auth@localhost:3000/astrona/fleet.git" main
cd / && rm -rf "$work"
