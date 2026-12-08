#!/usr/bin/env bash
# Deploy the online demo to the server over SSH, one approved run at a time (D-06, D-07, D-11).
#
# Usage:
#   bash scripts/deploy_demo.sh <preflight|deploy> --host USER@HOST --ref REF
#        [--staging|--production] [--target remote|local] [--dry-run]
#
#   preflight     read the server (one SSH session, nothing is changed)
#   deploy        preflight, send the committed ref, run scripts/demo_up.sh --server on the server, check the
#                 mounted files, then check the demo from this machine. Rerun it to update or to roll back.
#   --ref REF     the commit to ship. Only committed files are sent (git archive)
#   --staging     certificate of the Let's Encrypt staging environment (default)
#   --production  certificate of the Let's Encrypt production environment
#   --target local --dry-run
#                 deploy only: write the archive and the server commands into build/deploy-dryrun/ and
#                 connect to nothing
#
# Every run that connects needs DEPLOY_APPROVED=yes in its environment. Set it on the command line of that
# run only. Before anything is sent the script prints what it would connect to.
#
# A deploy is four SSH sessions (preflight; archive upload and unpack; demo_up.sh --server; mounted files and
# docker stats, read-only) and then scripts/check_demo.sh --external from this machine. The staging check
# trusts only deploy/letsencrypt-staging-roots.pem, the production check only the system trust store. SSH
# runs with BatchMode and strict host key checking: the server's key must already be in known_hosts.
#
# preflight passes when the server is Linux with Docker and Compose 2.24 or later, bash, python3, curl, flock
# and openssl, enough memory and disk (the limits below), and ports 80 and 443 each free or published only by
# the Caddy of the running demo (the Compose labels project basket-risk-demo and service caddy). So a deploy
# over a running demo needs no manual stop. Docker is never installed by this script.
#
# On the server: each commit is unpacked into /opt/basket-risk-board-releases/<sha> and demo_up.sh runs from
# there, never through the pointer link /opt/basket-risk-board, so every mounted path changes with the
# commit and Compose recreates the services that mount files of the checkout.
#
# No server address, user name or password is stored here: the server comes from --host. The passwords of
# the instance are generated on the server by demo_up.sh, stay in /opt/basket-risk-board-secrets, outside
# the releases, and are never sent from this machine or removed by a deploy.
#
# Environment:
#   DEPLOY_APPROVED  yes, required for every run that connects
#   DEPLOY_SSH       the ssh command, default ssh (the tests replace it)
#   DEPLOY_CHECK     the final check, default "bash scripts/check_demo.sh" (the tests replace it)
#
# Output: "DEPLOY-PLAN ..." lines first, then "PREFLIGHT ..." and "PREFLIGHT-FAIL <what>" or "PREFLIGHT-OK ...";
# for a deploy the server lines, "DEPLOY-STATS ..." and "DEPLOY-MOUNTS ok release=<sha> containers=<n>".
# Last line (exit 0): "PREFLIGHT-OK ..." (preflight), "DEPLOY-OK ref=<sha> address=<url> ca=<file|system>"
# or "DEPLOY-DRYRUN-OK ref=<sha> files=<n>". "DEPLOY-REFUSED not approved" (exit 3);
# "DEPLOY-FAIL <step> <reason>" (exit 1). A usage error exits 2.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

# the server layout
PROJECT=basket-risk-demo
RELEASES=/opt/basket-risk-board-releases
LINK=/opt/basket-risk-board
SECRETS=/opt/basket-risk-board-secrets
# the demo (D-07) and the two certificate authorities; constants, never user input
ADDRESS=sco.azizcotrim.tech
STAGING_CA=https://acme-staging-v02.api.letsencrypt.org/directory
PRODUCTION_CA=https://acme-v02.api.letsencrypt.org/directory
STAGING_ROOTS=deploy/letsencrypt-staging-roots.pem
# preflight limits. Measured in the phase 6 notes ("Sizing"): peak memory of the demo containers about
# 1273 MiB, installed size (images, data volume, container layer) about 7.6 GB. Required: twice that memory
# and about twice that size on disk; over a running demo, only room for a new release and for growth.
COMPOSE_MIN=2.24
RAM_NEED_MIB=2560
DISK_NEED_MIB=15360
DISK_NEED_RUNNING_MIB=5120
CHECK_WAIT=900

usage() {
  [ "$#" -eq 0 ] || echo "deploy_demo: $*" >&2
  echo "usage: $0 <preflight|deploy> --host USER@HOST --ref REF [--staging|--production] [--target remote|local] [--dry-run]" >&2
  exit 2
}
fail() { echo "DEPLOY-FAIL $*"; exit 1; }

# --- arguments ----------------------------------------------------------------------------------------

[ "$#" -ge 1 ] || usage
ACTION=$1
shift
case "$ACTION" in preflight | deploy) ;; *) usage ;; esac
HOST=""
REF=""
MODE=""
TARGET=remote
DRY_RUN=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --host) [ "$#" -ge 2 ] || usage; HOST=$2; shift 2 ;;
    --ref) [ "$#" -ge 2 ] || usage; REF=$2; shift 2 ;;
    --target) [ "$#" -ge 2 ] || usage; TARGET=$2; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    --staging) [ -z "$MODE" ] || usage "--staging and --production exclude each other"; MODE=staging; shift ;;
    --production) [ -z "$MODE" ] || usage "--staging and --production exclude each other"; MODE=production; shift ;;
    *) usage ;;
  esac
done
MODE=${MODE:-staging}
# a part that starts with "-" would be read by ssh as an option
[[ "$HOST" =~ ^[A-Za-z0-9._-]+@[A-Za-z0-9.-]+$ ]] && [[ "$HOST" != -* ]] && [[ "$HOST" != *@-* ]] \
  || usage "--host needs USER@HOST"
[ -n "$REF" ] || usage "--ref is required"
case "$TARGET" in
  remote) [ -z "$DRY_RUN" ] || usage "--dry-run needs --target local" ;;
  local) [ -n "$DRY_RUN" ] && [ "$ACTION" = deploy ] || usage "--target local is for deploy --dry-run only" ;;
  *) usage "--target is remote or local" ;;
esac
if [ "$MODE" = production ]; then
  ACME_CA=$PRODUCTION_CA
  TRUST=system
else
  ACME_CA=$STAGING_CA
  TRUST=file
fi

# --- the commit to ship -------------------------------------------------------------------------------

SHA=$(git rev-parse --verify --quiet --end-of-options "$REF^{commit}") || fail "ref not a commit: $REF"
[[ "$SHA" =~ ^[0-9a-f]{40}$ ]] || fail "ref not a commit: $REF"
# only committed files are shipped, so an uncommitted change would silently stay behind
changed=$(git status --porcelain --untracked-files=no) || fail "ref git status failed"
[ -z "$changed" ] || fail "ref uncommitted changes in tracked files, commit them first: $(head -n 3 <<<"$changed" | tr '\n' ' ')"
for path in compose.yaml compose.demo.yaml compose.demo-server.yaml deploy/Caddyfile scripts/bootstrap.sh \
  scripts/demo_up.sh; do
  git cat-file -e "$SHA:$path" 2>/dev/null || fail "ref $SHA has no $path"
done

RELEASE="$RELEASES/$SHA"

# --- what the server is told --------------------------------------------------------------------------

# prints facts only; this machine judges them
read -r -d '' PREFLIGHT_CMD <<'EOF' || true
# basket-risk-deploy: preflight (read-only)
echo "KERNEL $(uname -s)"
if [ -r /etc/os-release ]; then ( . /etc/os-release; echo "OS ${PRETTY_NAME:-unknown}" ); fi
awk '$1 == "MemTotal:" {print "MEMTOTAL_KB " $2} $1 == "MemAvailable:" {print "MEMAVAILABLE_KB " $2}' /proc/meminfo
df -Pk /opt | awk 'NR == 2 {print "DISK_KB " $4}'
for tool in bash python3 curl flock openssl; do
  if command -v "$tool" >/dev/null 2>&1; then echo "TOOL $tool ok"; else echo "TOOL $tool missing"; fi
done
if found=$(ss -Htln); then
  echo "LISTENERS ok"
  printf '%s\n' "$found" | sed 's/^/LISTEN-LINE /'
else
  echo "LISTENERS unreadable"
fi
if ! command -v docker >/dev/null 2>&1; then
  echo "DOCKER missing"
else
  if found=$(docker version --format '{{.Server.Version}}'); then echo "DOCKER $found"; else echo "DOCKER unreachable"; fi
  if found=$(docker compose version --short); then echo "COMPOSE $found"; else echo "COMPOSE missing"; fi
  for port in 80 443; do
    if found=$(docker ps --filter "publish=$port" --format '{{.Names}}|{{.Label "com.docker.compose.project"}}|{{.Label "com.docker.compose.service"}}'); then
      echo "PUBLISHERS $port ok"
      if [ -n "$found" ]; then printf '%s\n' "$found" | sed "s/^/PUBLISH $port /"; fi
    else
      echo "PUBLISHERS $port unreadable"
    fi
  done
  # without ids "docker stats" would report every container
  if ids=$(docker ps -q --filter label=com.docker.compose.project=@PROJECT@) && [ -n "$ids" ]; then
    echo "DEMO-RUNNING $(printf '%s\n' "$ids" | wc -l)"
    docker stats --no-stream --format 'DEMOMEM {{.Name}} {{.MemUsage}}' $ids
  fi
fi
echo PREFLIGHT-END
EOF
PREFLIGHT_CMD=${PREFLIGHT_CMD//@PROJECT@/$PROJECT}

UNPACK_CMD="# basket-risk-deploy: unpack the release and point the link at it
set -e
if [ -e $LINK ] && [ ! -L $LINK ]; then echo '$LINK exists and is not a symbolic link' >&2; exit 1; fi
mkdir -p $RELEASE
tar -xf - -C $RELEASE
ln -sfn $RELEASE $LINK"

# from the real release directory, never through the link: every mounted path changes with the release, so
# Compose recreates the services that mount files of the checkout
DEMO_UP_CMD="cd $RELEASE && BASKETRISK_DEMO_ADDRESS=$ADDRESS DEMO_ACME_CA=$ACME_CA BASKETRISK_DEMO_SECRETS=$SECRETS bash scripts/demo_up.sh --server"

MOUNTS_CMD="# basket-risk-deploy: mounted files and memory of the demo containers (read-only)
set -e
ids=\$(docker ps -q --filter label=com.docker.compose.project=$PROJECT)
if [ -n \"\$ids\" ]; then
  docker inspect --format 'CONTAINER {{.Name}}{{range .Mounts}}{{if eq .Type \"bind\"}}{{printf \"\\nMOUNT %s %s\" \$.Name .Source}}{{end}}{{end}}' \$ids
  docker stats --no-stream --format 'STATS {{.Name}} {{.MemUsage}} {{.CPUPerc}}' \$ids
fi
echo MOUNTS-END"

# --- what this run connects to ------------------------------------------------------------------------

echo "DEPLOY-PLAN host=$HOST ref=$SHA mode=$MODE acme=$ACME_CA"
echo "DEPLOY-PLAN connect ssh $HOST: preflight, read-only"
if [ "$ACTION" = deploy ]; then
  echo "DEPLOY-PLAN connect ssh $HOST: upload and unpack the archive into $RELEASE, point $LINK at it"
  echo "DEPLOY-PLAN connect ssh $HOST: demo_up.sh --server"
  echo "DEPLOY-PLAN connect ssh $HOST: mounted files and docker stats, read-only"
  trust_words="the system trust store"
  [ "$TRUST" = system ] || trust_words="only the roots of $STAGING_ROOTS"
  echo "DEPLOY-PLAN connect https://$ADDRESS from this machine: external check (HTTPS and HTTP requests, TCP probes of 1972 and 52773), trusting $trust_words"
fi

# --- dry run ------------------------------------------------------------------------------------------

if [ -n "$DRY_RUN" ]; then
  out=build/deploy-dryrun
  mkdir -p "$out" || fail "dry-run could not create $out"
  rm -f "$out"/*.tar
  git archive --format=tar -o "$out/$SHA.tar" "$SHA" || fail "dry-run git archive failed"
  {
    echo "# Server commands of: deploy --$MODE ref $SHA, one SSH session each, in this order."
    echo
    echo "# session: preflight"
    printf '%s\n\n' "$PREFLIGHT_CMD"
    echo "# session: upload (the archive is its standard input)"
    printf '%s\n\n' "$UNPACK_CMD"
    echo "# session: start"
    printf '%s\n\n' "$DEMO_UP_CMD"
    echo "# session: read-only"
    printf '%s\n' "$MOUNTS_CMD"
  } >"$out/commands.txt" || fail "dry-run could not write $out/commands.txt"
  files=$(tar -tf "$out/$SHA.tar" | grep -vc '/$') || fail "dry-run the archive holds no file"
  echo "DEPLOY-DRYRUN-OK ref=$SHA files=$files"
  exit 0
fi

# --- approval (D-11) ----------------------------------------------------------------------------------

if [ "${DEPLOY_APPROVED:-}" != yes ]; then
  echo "DEPLOY-REFUSED not approved"
  exit 3
fi

# --- preflight ----------------------------------------------------------------------------------------

read -r -a SSH <<<"${DEPLOY_SSH:-ssh}"
read -r -a CHECK <<<"${DEPLOY_CHECK:-bash scripts/check_demo.sh}"
TMP=$(mktemp -d) || fail "local could not create a temporary directory"
trap 'rm -rf "$TMP"' EXIT

# one SSH session; its standard input is the caller's
remote() {
  "${SSH[@]}" -o BatchMode=yes -o StrictHostKeyChecking=yes -o ServerAliveInterval=30 -- "$HOST" "$1"
}

preflight() {
  local rc=0
  remote "$PREFLIGHT_CMD" </dev/null >"$TMP/preflight" || rc=$?
  [ "$rc" -eq 0 ] || fail "preflight ssh exit $rc"
  python3 -I - "$TMP/preflight" "$PROJECT" "$COMPOSE_MIN" "$RAM_NEED_MIB" "$DISK_NEED_MIB" \
    "$DISK_NEED_RUNNING_MIB" <<'PY' || fail "preflight the server does not pass, see the PREFLIGHT-FAIL lines"
import re, sys

path, project, compose_min = sys.argv[1:4]
ram_need, disk_need, disk_need_running = map(int, sys.argv[4:7])
with open(path, encoding="utf-8", errors="replace") as fh:
    lines = fh.read().splitlines()

facts, tools, listening, publish_ok = {}, {}, set(), set()
publishers = {"80": [], "443": []}
demo_mib = 0.0
units = {"B": 1 / 1048576, "KiB": 1 / 1024, "MiB": 1, "GiB": 1024, "TiB": 1048576}
for line in lines:
    key, _, rest = line.partition(" ")
    if key == "TOOL":
        name, _, state = rest.partition(" ")
        tools[name] = state
    elif key == "LISTEN-LINE":
        columns = rest.split()
        if len(columns) >= 4:
            listening.add(columns[3].rsplit(":", 1)[-1])
    elif key == "PUBLISHERS":
        port, _, state = rest.partition(" ")
        if state == "ok":
            publish_ok.add(port)
    elif key == "PUBLISH":
        port, _, holder = rest.partition(" ")
        publishers[port].append((holder.split("|") + ["", ""])[:3])
    elif key == "DEMOMEM":
        used = re.match(r"\S+ ([0-9.]+)\s*([KMGT]iB|B)\b", rest)
        if used:
            demo_mib += float(used.group(1)) * units[used.group(2)]
    else:
        facts[key] = rest

problems = []


def mib(key):
    value = facts.get(key, "")
    return int(value) // 1024 if value.isdigit() else None


if "PREFLIGHT-END" not in lines:
    problems.append("answer the server answer is incomplete")
if facts.get("KERNEL") != "Linux":
    problems.append("os %s is not Linux" % facts.get("KERNEL", "unknown"))

total, available, disk = mib("MEMTOTAL_KB"), mib("MEMAVAILABLE_KB"), mib("DISK_KB")
demo = int(demo_mib)
running = facts.get("DEMO-RUNNING", "0").strip()
docker, compose = facts.get("DOCKER"), facts.get("COMPOSE", "missing")
print('PREFLIGHT server os="%s" docker=%s compose=%s ram_total_mib=%s ram_available_mib=%s demo_mib=%d '
      'demo_containers=%s disk_free_mib=%s' % (facts.get("OS", "unknown"), docker, compose, total, available,
                                               demo, running, disk))

# memory in use by the running demo counts as available: the deploy replaces those containers
if total is None or available is None:
    problems.append("ram could not be read")
else:
    if total < ram_need:
        problems.append("ram total %d MiB, needs %d MiB" % (total, ram_need))
    if available + demo < ram_need:
        problems.append("ram %d MiB usable (available %d + running demo %d), needs %d MiB"
                        % (available + demo, available, demo, ram_need))
# a running demo has its images and data on the disk already
need = disk_need_running if running != "0" else disk_need
if disk is None:
    problems.append("disk free space of /opt could not be read")
elif disk < need:
    problems.append("disk %d MiB free on /opt, needs %d MiB" % (disk, need))
for name in ("bash", "python3", "curl", "flock", "openssl"):
    if tools.get(name) != "ok":
        problems.append("tool %s missing" % name)
if facts.get("LISTENERS") != "ok":
    problems.append("listeners could not be read (ss -Htln)")

states = []
if docker in (None, "missing"):
    problems.append("docker missing (install is a separate approved step)")
elif docker == "unreachable":
    problems.append("docker unreachable (the SSH user cannot talk to the Docker daemon)")
else:
    found = re.match(r"v?(\d+)\.(\d+)", compose)
    if not found:
        problems.append("compose missing (needs %s or later)" % compose_min)
    elif tuple(map(int, found.groups())) < tuple(map(int, compose_min.split("."))):
        problems.append("compose %s is older than %s" % (compose, compose_min))
    # free, or published by the Caddy of this demo only; a name proves nothing, the Compose labels do
    for port in ("80", "443"):
        if port not in publish_ok:
            problems.append("port %s publishers could not be read" % port)
            continue
        others = [h for h in publishers[port] if (h[1], h[2]) != (project, "caddy")]
        if others:
            problems.append("port %s busy %s" % (port, ", ".join(
                "%s project=%s service=%s" % (n, p or "-", s or "-") for n, p, s in others)))
        elif publishers[port]:
            states.append("port%s=demo" % port)
        elif port in listening:
            problems.append("port %s busy host process" % port)
        else:
            states.append("port%s=free" % port)

for problem in problems:
    print("PREFLIGHT-FAIL " + problem)
if problems:
    sys.exit(1)
print('PREFLIGHT-OK os="%s" compose=%s %s' % (facts.get("OS", "unknown"), compose, " ".join(states)))
PY
}

if [ "$ACTION" = preflight ]; then
  preflight
  exit 0
fi

# --- deploy -------------------------------------------------------------------------------------------

# everything this machine needs is ready before the first connection
git archive --format=tar -o "$TMP/release.tar" "$SHA" || fail "archive git archive failed"
[ "$MODE" = production ] || [ -f "$STAGING_ROOTS" ] || fail "check $STAGING_ROOTS is missing"

preflight

rc=0
remote "$UNPACK_CMD" <"$TMP/release.tar" || rc=$?
[ "$rc" -eq 0 ] || fail "upload ssh exit $rc"

# the server output is shown as it comes
remote "$DEMO_UP_CMD" </dev/null | tee "$TMP/demo-up"
rc=${PIPESTATUS[0]}
if [ "$rc" -ne 0 ]; then
  reason=$(grep -m 1 -E '^(DEMO-UP-FAIL|DEMO-UP-REFUSED|BOOTSTRAP-FAIL) ' "$TMP/demo-up" || tail -n 1 "$TMP/demo-up")
  fail "demo-up ssh exit $rc: ${reason:-no output}"
fi
# demo_up.sh reads these two back from the configuration Caddy will run with
echoed=$(grep '^DEMO-UP caddy ' "$TMP/demo-up" | tr -d '\r')
[ "$echoed" = "DEMO-UP caddy ca=$ACME_CA host=$ADDRESS" ] || fail "caddy $(head -n 1 <<<"${echoed:-missing}")"

rc=0
remote "$MOUNTS_CMD" </dev/null >"$TMP/mounts" || rc=$?
[ "$rc" -eq 0 ] || fail "mounts ssh exit $rc"
grep -qx MOUNTS-END "$TMP/mounts" || fail "mounts the server answer is incomplete"
sed -n 's/^STATS /DEPLOY-STATS /p' "$TMP/mounts"
containers=$(grep -c '^CONTAINER ' "$TMP/mounts")
[ "$containers" -gt 0 ] || fail "stale-mount none"
while read -r marker name source; do
  [ "$marker" = MOUNT ] || continue
  case "$source" in
    *"/../"*) fail "stale-mount ${name#/} $source" ;;
    "$RELEASE"/* | "$SECRETS"/*) ;;
    *) fail "stale-mount ${name#/} $source" ;;
  esac
done <"$TMP/mounts"
echo "DEPLOY-MOUNTS ok release=$SHA containers=$containers"

# from outside; the trust of the check shows which authority signed the certificate that is served
check_args=(--base "https://$ADDRESS" --external --wait "$CHECK_WAIT")
[ "$MODE" = production ] || check_args+=(--ca-file "$STAGING_ROOTS")
"${CHECK[@]}" "${check_args[@]}" </dev/null | tee "$TMP/check"
rc=${PIPESTATUS[0]}
last=$(tail -n 1 "$TMP/check")
[ "$rc" -eq 0 ] && [[ "$last" == "CHECK-DEMO-OK "* ]] || fail "check ${last:-no output, exit $rc}"
echo "DEPLOY-OK ref=$SHA address=https://$ADDRESS ca=$TRUST"
