#!/usr/bin/env bash
# deploy.sh: deploys the voting app on the three servers, in order: data, then worker, then web.
# Run it from the repository folder after terraform apply:   ./deploy.sh
# It must be safe to run twice (idempotent): every step checks before it changes something.
#
# DONE FOR YOU: reading the addresses, SSH through the jump host, waiting for the servers, installing the
# packages, fetching the app code, and tier 3 (the web machine) as an EXAMPLE.
# YOUR JOB: the TODO blocks of tier 1 (data) and tier 2 (worker), and the host names redis and db.
set -euo pipefail
cd "$(dirname "$0")"

# ---------- Done for you: the addresses come from terraform output, never written by hand ----------
TF="terraform -chdir=terraform"
WEB_IP=$($TF output -raw web_public_ip)
WORKER=$($TF output -raw worker_private_ip)   # TODO 7 in terraform/outputs.tf
DATA=$($TF output -raw data_private_ip)       # TODO 7 in terraform/outputs.tf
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
# By default the apps connect to the host names "redis" and "db". Each app also reads environment variables that
# override them (look in vote/app.py, worker/Program.cs and result/server.js). Choose how your services will find
# the data server ($DATA) and explain why:
#   a) make the names resolve: a line in /etc/hosts, added only if it is not there yet, for example
#        on_web "grep -q ' redis\$' /etc/hosts || echo '$DATA redis' | sudo tee -a /etc/hosts >/dev/null"
#   b) put the address in each service's systemd unit (Environment=REDIS_HOST=... and so on), written from $DATA
#   c) a private DNS zone in Terraform (see the brief's stretch goals)

echo "== 1/3 data machine: Redis and PostgreSQL ($DATA) =="
# ---------- TODO tier 1: Redis and PostgreSQL ----------
# Run the commands on the data server with:   on "$DATA" "sudo bash -s" <<REMOTE ... REMOTE
# (everything between the two REMOTE lines runs there as root; write \$ for a $ that the server must expand)
#  1. Redis listens only on 127.0.0.1 after install: make it also listen on $DATA
#     (the "bind" line of /etc/redis/redis.conf), set protected-mode no, and restart redis-server.
#  2. PostgreSQL: listen on localhost AND $DATA (listen_addresses in postgresql.conf, in /etc/postgresql/*/main/),
#     allow the subnets of the web and worker servers in pg_hba.conf, for example
#        host postgres postgres 10.0.1.0/24 scram-sha-256
#     (add each line only if it is not there yet: grep -q ... || echo ... >>), and restart postgresql.
#  3. Give the user postgres the password the apps use:  sudo -u postgres psql -c "ALTER USER postgres PASSWORD 'postgres'"
# Health check, then the script stops here if it fails (set -e):
#   on "$DATA" "redis-cli -h $DATA ping | grep -q PONG"

echo "== 2/3 worker ($WORKER) =="
# ---------- TODO tier 2: the worker (.NET) ----------
#  1. On the worker:   on "$WORKER" "sudo bash -s" <<REMOTE
#        $fetch_code                     (the code and the user, as in tier 3 below)
#        cd /opt/voting/src/worker
#        systemctl stop worker 2>/dev/null || true     (see the note below: do this BEFORE publish)
#        dotnet publish -c Release -o /opt/voting/publish --self-contained false -nologo -v q
#        chown -R voting:voting /opt/voting
#      REMOTE
#     Why stop the worker first? A running worker keeps its files open, and the SECOND run of this script
#     would fail with "Unable to copy file ... Worker.pdb ... being used by another process". Do not hide
#     the output of dotnet publish with >/dev/null: it prints its errors on stdout, and you would see nothing.
#  2. Install and start systemd/worker.service (copy the loop of tier 3 below, with worker instead of vote/result).
#     In systemd/worker.service:  WorkingDirectory=/opt/voting/publish  and  ExecStart=/usr/bin/dotnet Worker.dll
#  3. Health check: wait a few seconds, then   on "$WORKER" 'systemctl is-active worker'

echo "== 3/3 web machine: vote and result ($WEB_IP) =="
# ---------- EXAMPLE (done): the web machine ----------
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
# install each unit file from systemd/ and (re)start the service
for svc in vote result; do
  on_web "sudo tee /etc/systemd/system/$svc.service >/dev/null && sudo systemctl daemon-reload && sudo systemctl enable $svc >/dev/null 2>&1 && sudo systemctl restart $svc" < "systemd/$svc.service"
done

echo "== smoke test =="
for _ in $(seq 1 30); do [ "$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "http://$WEB_IP/" || true)" = 200 ] && break; sleep 2; done
curl -s -o /dev/null -w 'vote page: %{http_code}\n' "http://$WEB_IP/"
curl -s -o /dev/null -w 'result page: %{http_code}\n' --max-time 10 "http://$WEB_IP:8080/"
echo "DEPLOYED: vote http://$WEB_IP/  result http://$WEB_IP:8080/"
