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
# No server address, user name or password is stored here: the server comes from --host. The passwords of
# the instance are generated on the server by demo_up.sh, stay in a directory outside the releases and are
# never sent from this machine or removed by a deploy.
#
# Environment:
#   DEPLOY_APPROVED  yes, required for every run that connects
#
# Output: "DEPLOY-PLAN ..." lines first. Last line "DEPLOY-DRYRUN-OK ref=<sha> files=<n>" (exit 0),
# "DEPLOY-REFUSED not approved" (exit 3) or "DEPLOY-FAIL <step> <reason>" (exit 1). A usage error exits 2.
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
    echo "# Server commands of: deploy --$MODE ref $SHA. The preflight session runs first."
    echo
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

fail "remote not built yet"
