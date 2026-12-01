# Runs inside the Gitea pod: clones astrona/fleet, sets relay to 3 replicas, pushes.
set -eu
auth='astrona:fleet-pass-169'
work=$(mktemp -d)
cd "$work"
git clone -q "http://$auth@localhost:3000/astrona/fleet.git" fleet
cd fleet
sed -i 's/replicas: 2/replicas: 3/' apps/deployment.yaml
git -c user.name=Astrona -c user.email=astrona@example.com commit -q -am 'Scale relay to 3 replicas'
git push -q origin main
cd / && rm -rf "$work"
