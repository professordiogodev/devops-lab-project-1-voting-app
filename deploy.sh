#!/usr/bin/env bash
# deploy.sh: deploys the voting app on the three servers, in order: data, then worker, then web.
# Run it from the repository folder after terraform apply:   ./deploy.sh
# It must be safe to run twice (idempotent): every step checks before it changes something.
#
# DONE FOR YOU: reading the addresses, SSH through the jump host, waiting for the servers, installing the
# packages, fetching the app code, and the build of the web machine (tier 3) as an EXAMPLE.
# YOUR JOB: the TODO blocks (tier 1 data, tier 2 worker, and the services of tier 3), your unit files in systemd/,
# and the host names redis and db.
set -euo pipefail
cd "$(dirname "$0")"

# ---------- Done for you: the addresses come from terraform output, never written by hand ----------
TF="terraform -chdir=terraform"
WEB_IP=$($TF output -raw web_public_ip)
WORKER=$($TF output -raw worker_private_ip)   # your outputs, see terraform/outputs.tf
DATA=$($TF output -raw data_private_ip)       # your outputs, see terraform/outputs.tf
REPO=https://github.com/professordiogodev/ironhack-project-1   # NOT dockersamples: this copy has fixes
REF=2963841                                   # the commit everybody uses

# ---------- Done for you: SSH helpers ----------
#   on_web COMMAND          runs COMMAND on the web-server (the jump host)
#   on IP COMMAND           runs COMMAND on a private server, through the jump host
# A rebuilt server gets new host keys: this project keeps its own known_hosts file and starts it fresh.
rm -f .known_hosts
SSH_OPTS=(-i votingapp.pem -o IdentitiesOnly=yes -o UserKnownHostsFile=.known_hosts -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o LogLevel=ERROR)
PROXY="ssh -i votingapp.pem -o IdentitiesOnly=yes -o UserKnownHostsFile=.known_hosts -o StrictHostKeyChecking=accept-new -o LogLevel=ERROR -W %h:%p ubuntu@$WEB_IP"
on_web() { ssh "${SSH_OPTS[@]}" ubuntu@"$WEB_IP" "$@"; }
on() { local ip=$1; shift; ssh "${SSH_OPTS[@]}" -o ProxyCommand="$PROXY" ubuntu@"$ip" "$@"; }

# ---------- Done for you: wait until each server finished booting, and make sure its packages are there ----------
wait_up() { for _ in $(seq 1 60); do "$@" 'cloud-init status --wait >/dev/null 2>&1; true' 2>/dev/null && return 0; sleep 5; done; echo "a server never came up" >&2; return 1; }
ensure() { local pkgs=$1; shift; "$@" "sudo apt-get update -qq >/dev/null && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq $pkgs >/dev/null"; }

echo "== waiting for the three servers =="
wait_up on_web; wait_up on "$WORKER"; wait_up on "$DATA"
ensure "redis-server postgresql" on "$DATA"
ensure "dotnet-sdk-10.0 git" on "$WORKER"
ensure "python3-venv nodejs npm git" on_web

# ---------- Done for you: the code and the service user, used on each app server ----------
# (creates the system user "voting" if it is missing, and checks out the right commit in /opt/voting/src)
fetch_code='set -euo pipefail
id voting >/dev/null 2>&1 || useradd --system --home /opt/voting --shell /usr/sbin/nologin voting
mkdir -p /opt/voting
[ -d /opt/voting/src/.git ] || git clone -q '"$REPO"' /opt/voting/src
git -c safe.directory=/opt/voting/src -C /opt/voting/src fetch -q origin
git -c safe.directory=/opt/voting/src -C /opt/voting/src checkout -q -f '"$REF"

# ---------- TODO: how the apps find Redis and PostgreSQL ----------
# By default the apps connect to the host names "redis" and "db", and each app reads environment variables that
# can override them (look in app/vote, app/worker and app/result). Choose how your services will find the data
# server ($DATA), and be ready to explain why:
#   a) make the names resolve;  b) put the address in each service's systemd unit;  c) a private DNS zone.
# Whatever you choose, running this script twice must not add the same thing twice.

echo "== 1/3 data machine: Redis and PostgreSQL ($DATA) =="
# ---------- TODO tier 1: Redis and PostgreSQL ----------
# Goal: Redis and PostgreSQL are installed (the packages are already there) and configured on the data server so that:
#   - Redis answers PONG to a ping coming from ANOTHER machine, not only from the data server itself;
#   - PostgreSQL accepts the connections the apps make, from the web and worker subnets and from nowhere else, with
#     the user and password the apps use by default (or the ones you set, see the brief's stretch goals).
# Hints: the commands run on the data server with   on "$DATA" "sudo bash -s" <<REMOTE ... REMOTE
# (write \$ for a $ that the server must expand). Read the services' config files under /etc/redis and
# /etc/postgresql. Every change must be safe to run a second time.
# End with a health check; set -e stops the script if it fails.

echo "== 2/3 worker ($WORKER) =="
# ---------- TODO tier 2: the worker (.NET) ----------
# Goal: the worker runs on the worker server as a systemd service (write systemd/worker.service),
# built from the code in /opt/voting/src/worker, and it is connected to Redis and PostgreSQL.
# Hints: the code and the "voting" user come from $fetch_code (see tier 3 for how it is used). The .NET SDK is already
# installed. End with a health check (is the service active? what does its journal say?).

echo "== 3/3 web machine: vote and result ($WEB_IP) =="
# ---------- EXAMPLE (done): the build on the web machine ----------
on_web "sudo bash -s" <<REMOTE
$fetch_code
rm -rf /opt/voting/vote /opt/voting/result && mkdir -p /opt/voting/vote /opt/voting/result
cp -a /opt/voting/src/vote/. /opt/voting/vote/
cp -a /opt/voting/src/result/. /opt/voting/result/
python3 -m venv /opt/voting/vote/.venv
/opt/voting/vote/.venv/bin/pip install -q -r /opt/voting/vote/requirements.txt
cd /opt/voting/result && npm ci --omit=dev --silent
chown -R voting:voting /opt/voting
REMOTE
# ---------- TODO tier 3: run vote and result as services ----------
# Goal: vote (port 80) and result (port 8080) run on the web server as systemd services, from your unit files in
# systemd/, and come back by themselves after a crash or a reboot. Running this script again must be safe.

echo "== smoke test =="
for _ in $(seq 1 30); do [ "$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "http://$WEB_IP/" || true)" = 200 ] && break; sleep 2; done
curl -s -o /dev/null -w 'vote page: %{http_code}\n' "http://$WEB_IP/"
curl -s -o /dev/null -w 'result page: %{http_code}\n' --max-time 10 "http://$WEB_IP:8080/"
echo "DEPLOYED: vote http://$WEB_IP/  result http://$WEB_IP:8080/"
