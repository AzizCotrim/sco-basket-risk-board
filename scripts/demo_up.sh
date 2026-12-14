#!/usr/bin/env bash
# Demo mode (D-08, D-10, D-26): the unchanged app on replayed weather behind a proxy that forwards only the
# briefing and the Lot API, to a read-only IRIS account. Visitors need no login (the author's change of D-26,
# 2026-12-14). Today is 2026-12-11 and the board stays at 2026-11-26T17:00.
#
# Usage:
#   bash scripts/demo_up.sh [--local]            this machine, http://localhost:8080 (default)
#   bash scripts/demo_up.sh --server             the server, https://<BASKETRISK_DEMO_ADDRESS>
#   bash scripts/demo_up.sh --server --render-only DIR
#                                                render and prove the proxy files into DIR, start nothing
#
# It always uses its own Compose project, basket-risk-demo, whatever the shell holds, so an installed
# instance (basket-risk-board) is never touched. Remove the demo and its data with
#   docker compose -p basket-risk-demo down -v
#
# Environment:
#   BASKETRISK_DEMO_USER     name of the read-only IRIS account; else read from deploy/demo.env
#   DEMO_HTTP_PORT           host port of the proxy; default 8080 (--local) or 80 (--server)
#   BASKETRISK_DEMO_ADDRESS  --server only, required: the host name of the demo
#   DEMO_ACME_CA             --server only, required: the ACME directory URL of the certificate authority
#   BASKETRISK_DEMO_SECRETS  directory of the generated passwords, default build/demo/secrets
#
# The passwords of the IRIS accounts are generated once on this machine, kept in the secrets directory
# (mode 700, never in git, never printed) and reused. The proxy replaces the Authorization header of every
# request it forwards with the login of the read-only account.
#
# Demo mode also keeps the Analytics result cache of namespace SC in the temporary database IRISTEMP, so
# that the read-only account can compute the supplier KPI (DemoUser.EnsureCacheMapping). It gives
# UnknownUser a random password that is not stored, and stops unless the instance proves that the account
# only reads (DemoUser.Verify) and that no enabled account has the shipped password (CheckDefaults). When
# any account step fails, the proxy is stopped before the run ends.
#
# Output: "DEMO-UP target container=<name>", the BOOTSTRAP and check lines, and last
# "DEMO-UP-OK address=<url> user=<name>" (exit 0). --server also prints
# "DEMO-UP caddy ca=<url> host=<address>"; --render-only ends with "DEMO-UP-RENDERED dir=...".
# "DEMO-UP-FAIL <step> <reason>" (exit 1); a usage or settings error exits 2 before any docker call;
# "DEMO-UP-REFUSED <reason>" (exit 3) when the target would be the wrong instance.
set -uo pipefail

AUTHOR_CONTAINER=sco-ce-setup-sco-1
if [ "${SCO_CONTAINER:-}" = "$AUTHOR_CONTAINER" ]; then
  echo "DEMO-UP-REFUSED SCO_CONTAINER points at the author's instance"
  exit 3
fi

cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

NAME_PATTERN='^[A-Za-z][A-Za-z0-9_.-]{2,31}$'
LABEL='[a-z0-9]([a-z0-9-]*[a-z0-9])?'
ADDRESS_PATTERN="^$LABEL(\\.$LABEL)+\$"
CA_PATTERN='^https://[A-Za-z0-9.-]+(:[0-9]+)?/[A-Za-z0-9._/-]*$'
# rendered into the local configuration so that acme_ca is never empty; the plain HTTP site never calls it
STAGING_CA=https://acme-staging-v02.api.letsencrypt.org/directory
STAGE=/tmp/basketrisk-demo

usage() {
  [ "$#" -eq 0 ] || echo "demo_up: $*" >&2
  echo "usage: $0 [--local | --server [--render-only DIR]]" >&2
  exit 2
}
fail() { echo "DEMO-UP-FAIL $*"; exit 1; }
refuse() { echo "DEMO-UP-REFUSED $*"; exit 3; }

MODE=""
RENDER_ONLY=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --local)  [ -z "$MODE" ] || usage; MODE=local; shift ;;
    --server) [ -z "$MODE" ] || usage; MODE=server; shift ;;
    --render-only) [ "$#" -ge 2 ] && [ -n "$2" ] && [ -z "$RENDER_ONLY" ] || usage; RENDER_ONLY=$2; shift 2 ;;
    *) usage ;;
  esac
done
MODE=${MODE:-local}
[ -z "$RENDER_ONLY" ] || [ "$MODE" = server ] || usage "--render-only needs --server"

# Project, files and port, resolved once and exported before the first docker compose call, so that this
# script and the ones it runs act on the same project.
export COMPOSE_PROJECT_NAME=basket-risk-demo
export COMPOSE_FILE=compose.yaml:compose.demo.yaml
default_port=8080
if [ "$MODE" = server ]; then
  export COMPOSE_FILE="$COMPOSE_FILE:compose.demo-server.yaml"
  default_port=80
fi
unset COMPOSE_PATH_SEPARATOR COMPOSE_PROFILES COMPOSE_ENV_FILES
PORT=${DEMO_HTTP_PORT:-$default_port}
[[ "$PORT" =~ ^[1-9][0-9]{0,4}$ ]] && [ "$PORT" -le 65535 ] || usage "DEMO_HTTP_PORT is not a port number"
export DEMO_HTTP_PORT=$PORT
# demo mode is replay only (D-10) and works in namespace SC
export BASKETRISK_WEATHER_URL=""
export IRIS_NS=SC

if [ "$MODE" = server ]; then
  ADDRESS=${BASKETRISK_DEMO_ADDRESS:-}
  ACME_CA=${DEMO_ACME_CA:-}
  [[ "$ADDRESS" =~ $ADDRESS_PATTERN ]] || usage "BASKETRISK_DEMO_ADDRESS is missing or not a lowercase host name"
  [[ "$ACME_CA" =~ $CA_PATTERN ]] || usage "DEMO_ACME_CA is missing or not an https ACME directory URL"
  SITE=$ADDRESS
  ORIGIN="https://$ADDRESS"
else
  ACME_CA=$STAGING_CA
  SITE=http://:80
  ORIGIN="http://localhost:$PORT"
fi

# The value of one NAME=value line of deploy/demo.env, without surrounding quotes. The file is not run.
from_file() {
  local value=""
  [ -f deploy/demo.env ] && value=$(sed -n "s/^$1=//p" deploy/demo.env | head -n 1)
  value=${value%$'\r'}
  if [[ "$value" =~ ^\'(.*)\'$ ]] || [[ "$value" =~ ^\"(.*)\"$ ]]; then value=${BASH_REMATCH[1]}; fi
  printf '%s' "$value"
}
DEMO_USER_NAME=${BASKETRISK_DEMO_USER:-$(from_file BASKETRISK_DEMO_USER)}
[[ "$DEMO_USER_NAME" =~ $NAME_PATTERN ]] \
  || usage "BASKETRISK_DEMO_USER (environment or deploy/demo.env) is missing or not an accepted account name"

for tool in docker openssl python3; do
  command -v "$tool" >/dev/null || fail "tools $tool is required"
done
CADDY_IMAGE=$(grep -m 1 -oE 'caddy:[0-9.]+@sha256:[0-9a-f]{64}' compose.demo.yaml) \
  || fail "tools no pinned caddy image in compose.demo.yaml"

# --- generated passwords and rendered files ------------------------------------------------------------

absolute() { case "$1" in /*) printf '%s' "$1" ;; *) printf '%s/%s' "$PWD" "$1" ;; esac; }
DEMO_RENDER_DIR=$(absolute "${RENDER_ONLY:-build/demo}")
BASKETRISK_DEMO_SECRETS=$(absolute "${BASKETRISK_DEMO_SECRETS:-build/demo/secrets}")
export DEMO_RENDER_DIR BASKETRISK_DEMO_SECRETS
ADMIN_FILE="$BASKETRISK_DEMO_SECRETS/admin-password"
INTERNAL_FILE="$BASKETRISK_DEMO_SECRETS/demo-password"

# A new admin password cannot open an instance that took an older one: say so instead of failing later.
if [ -z "$RENDER_ONLY" ] && [ ! -s "$ADMIN_FILE" ] \
   && docker volume inspect "${COMPOSE_PROJECT_NAME}_durable" >/dev/null 2>&1; then
  fail "secrets the demo data exists but $ADMIN_FILE does not; put the file back, or remove the demo with docker compose -p $COMPOSE_PROJECT_NAME down -v"
fi

# closed to other users of this machine; restored below, so the steps that follow create files as usual
previous_umask=$(umask)
umask 077
mkdir -p "$DEMO_RENDER_DIR" "$BASKETRISK_DEMO_SECRETS" || fail "render could not create the directories"
[ -n "$RENDER_ONLY" ] || chmod 700 "$DEMO_RENDER_DIR" || fail "render could not close $DEMO_RENDER_DIR"
chmod 700 "$BASKETRISK_DEMO_SECRETS" || fail "render could not close the secrets directory"
for file in "$ADMIN_FILE" "$INTERNAL_FILE"; do
  if [ ! -s "$file" ]; then
    openssl rand -hex 24 >"$file" || fail "render openssl rand failed"
  fi
  chmod 600 "$file" || fail "render could not close $file"
done

DEMO_USER_NAME="$DEMO_USER_NAME" DEMO_SITE="$SITE" DEMO_CA="$ACME_CA" \
python3 -I - "$DEMO_RENDER_DIR" "$ADMIN_FILE" "$INTERNAL_FILE" <<'PY' || fail "render could not write the files"
import base64, os, sys

out, admin_file, internal_file = sys.argv[1:4]


def first_line(path):
    with open(path, encoding="ascii") as fh:
        return fh.readline().strip()


def write(path, text, mode):
    with open(path + ".new", "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)
    os.chmod(path + ".new", mode)
    os.replace(path + ".new", path)


def replaced(text, old, new):
    if text.count(old) != 1:
        sys.exit("demo_up: deploy/webgateway/CSP.ini no longer has exactly one line %r" % old.strip())
    return text.replace(old, new)


# The web server user of the gateway container reads these two files, so they are readable inside their own
# directory; on this machine the directory above keeps other users out.
gateway = os.path.join(out, "webgateway")
os.makedirs(gateway, exist_ok=True)
os.chmod(gateway, 0o755)
with open("deploy/webgateway/CSP.conf", encoding="utf-8") as fh:
    write(os.path.join(gateway, "CSP.conf"), fh.read(), 0o644)
with open("deploy/webgateway/CSP.ini", encoding="utf-8") as fh:
    ini = fh.read()
ini = replaced(ini, "\nSystem_Manager=*.*.*.*\n", "\nSystem_Manager=127.0.0.1\n")
ini = replaced(ini, "\nPassword=]]]U1lT\n", "\nPassword=%s\n" % first_line(admin_file))
write(os.path.join(gateway, "CSP.ini"), ini, 0o644)

login = "%s:%s" % (os.environ["DEMO_USER_NAME"], first_line(internal_file))
values = (
    ("DEMO_ADDRESS", os.environ["DEMO_SITE"]),
    ("DEMO_ACME_CA", os.environ["DEMO_CA"]),
    ("DEMO_UPSTREAM_AUTH", "Basic " + base64.b64encode(login.encode("ascii")).decode("ascii")),
)
# single quotes: Compose then takes each value literally
if any("'" in value or "\n" in value for _, value in values):
    sys.exit("demo_up: a value of caddy.env holds a quote or a newline")
write(os.path.join(out, "caddy.env"), "".join("%s='%s'\n" % pair for pair in values), 0o600)
PY
umask "$previous_umask"

# --- server: the certificate authority and the host reach Caddy ---------------------------------------

# Reads the environment Compose resolves for the caddy service, adapts the Caddyfile with it in the pinned
# image and compares. The values hold secrets, so nothing but the verdict is printed.
prove_caddy() {
  local resolved
  resolved=$(docker compose config --format json) || { echo "DEMO-UP-FAIL caddy docker compose config failed"; return 1; }
  RESOLVED="$resolved" python3 -I - "$CADDY_IMAGE" "$PWD/deploy/Caddyfile" "$ACME_CA" "$ADDRESS" <<'PY'
import json, os, subprocess, sys

image, caddyfile, ca, address = sys.argv[1:5]


def fail(reason):
    print("DEMO-UP-FAIL caddy " + reason)
    sys.exit(1)


def walk(node, name):
    if isinstance(node, dict):
        for key, value in node.items():
            if key == name:
                yield value
            yield from walk(value, name)
    elif isinstance(node, list):
        for value in node:
            yield from walk(value, name)


try:
    environment = json.loads(os.environ.pop("RESOLVED"))["services"]["caddy"]["environment"]
except (ValueError, KeyError, TypeError):
    fail("Compose resolves no environment for the caddy service")
# "config" writes a literal $ as $$
environment = {name: (value or "").replace("$$", "$") for name, value in environment.items()}
command = ["docker", "run", "--rm", "--network", "none", "-v", caddyfile + ":/etc/caddy/Caddyfile:ro"]
for name in sorted(environment):
    command += ["-e", name]
command += [image, "caddy", "adapt", "--config", "/etc/caddy/Caddyfile", "--adapter", "caddyfile"]
done = subprocess.run(command, env=dict(os.environ, **environment), capture_output=True, text=True, timeout=300)
if done.returncode != 0:
    fail("caddy adapt exit %d" % done.returncode)
try:
    config = json.loads(done.stdout)
    issuers = [x for found in walk(config["apps"]["tls"], "issuers") for x in found]
except (ValueError, KeyError, TypeError):
    fail("the adapted configuration has no certificate issuer")
if not issuers or any(x.get("module") != "acme" or x.get("ca") != ca for x in issuers):
    fail("the certificate issuers are not exactly the ACME CA %s" % ca)
hosts = {h for found in walk(config["apps"]["http"], "host") if isinstance(found, list) for h in found}
if hosts != {address}:
    fail("the host matchers are not exactly %s" % address)
print("DEMO-UP caddy ca=%s host=%s" % (ca, address))
PY
}

if [ "$MODE" = server ]; then
  prove_caddy || exit 1
  if [ -n "$RENDER_ONLY" ]; then
    echo "DEMO-UP-RENDERED dir=$RENDER_ONLY ca=$ACME_CA host=$ADDRESS"
    exit 0
  fi
fi

# --- instance -----------------------------------------------------------------------------------------

docker compose up -d --wait || fail "up docker compose up -d --wait failed (see docker compose -p $COMPOSE_PROJECT_NAME logs)"

# Every IRIS call from here goes to the sco container of this project and to no other.
TARGET=$(docker compose ps --format '{{.Name}}' sco) || refuse "the sco container of $COMPOSE_PROJECT_NAME could not be read"
[[ "$TARGET" =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*$ ]] || refuse "no single running sco container in $COMPOSE_PROJECT_NAME"
[ "$TARGET" != "$AUTHOR_CONTAINER" ] || refuse "the target is the author's instance"
if [ -n "${SCO_CONTAINER:-}" ] && [ "$SCO_CONTAINER" != "$TARGET" ]; then
  echo "DEMO-UP note inherited SCO_CONTAINER=$SCO_CONTAINER replaced by $TARGET"
fi
export SCO_CONTAINER="$TARGET"
echo "DEMO-UP target container=$SCO_CONTAINER"

bash scripts/bootstrap.sh --no-http-checks || fail "bootstrap see the BOOTSTRAP-FAIL line above"

# --- the read-only account ----------------------------------------------------------------------------

unstage() { docker exec -u root "$SCO_CONTAINER" rm -rf "$STAGE" >/dev/null 2>&1; }
# The proxy already serves at this point, so a failed account step stops it (review WR-03). A transient
# error then takes the demo down too, which is the safe direction.
fail_closed() {
  docker compose stop caddy >&2 || echo "DEMO-UP note the proxy could not be stopped" >&2
  fail "$@"
}
trap unstage EXIT
unstage
docker exec -u root "$SCO_CONTAINER" mkdir -p -m 700 "$STAGE" \
  && docker cp "$INTERNAL_FILE" "$SCO_CONTAINER:$STAGE/password" >/dev/null \
  && docker exec -u root "$SCO_CONTAINER" chown -R 51773:51773 "$STAGE" \
  || fail_closed "account could not stage the password file"

# one ObjectScript call that must print the given marker; the transcript is shown only on failure
account() {
  local marker=$1 call=$2 out rc=0
  out=$(bash scripts/iris.sh "$call" 2>&1) || rc=$?
  if [ "$rc" -ne 0 ] || ! grep -q "^$marker " <<<"$out"; then
    printf '%s\n' "$out" >&2
    fail_closed "account $(grep -m 1 '^@@DEMO-' <<<"$out" || echo "no $marker line (iris.sh exit $rc)")"
  fi
  grep "^$marker " <<<"$out"
}
account @@DEMO-USER-OK "do ##class(BasketRisk.Setup.DemoUser).Ensure(\"$DEMO_USER_NAME\",\"$STAGE/password\")"
unstage
# the on-time card needs the Analytics result cache in a database the read-only account may write
account @@DEMO-CACHE-OK "do ##class(BasketRisk.Setup.DemoUser).EnsureCacheMapping()"
# UnknownUser has no role, so the first-start password file left it with the shipped password
account @@DEMO-PASSWORD-OK "do ##class(BasketRisk.Setup.DemoUser).ReplacePassword()"
# the proof, asked of the instance: the account only reads, and no enabled account has the shipped password
account @@DEMO-VERIFY-OK "do ##class(BasketRisk.Setup.DemoUser).Verify(\"$DEMO_USER_NAME\")"
account @@DEMO-DEFAULTS-OK "do ##class(BasketRisk.Setup.DemoUser).CheckDefaults()"

# --- checks -------------------------------------------------------------------------------------------

# Runs a check script; shows its OK line, or its whole output and fails.
check() {
  local script=$1 marker=$2 out rc=0
  shift 2
  out=$(bash "scripts/$script" "$@" 2>&1) || rc=$?
  if [ "$rc" -ne 0 ] || ! grep -q "^$marker-OK " <<<"$out"; then
    printf '%s\n' "$out" >&2
    fail "checks $script exit $rc: $(grep -m 1 -E "^($marker-|DIFF )" <<<"$out" || echo 'no result line')"
  fi
  grep "^$marker-OK " <<<"$out"
}

if [ "$MODE" = local ]; then
  # Through the open proxy. The login sent is that of a user that does not exist, so each 200 also shows
  # that the proxy replaced it, and no existing account can collect failed logins. The auth steps are left
  # out, they are a property of the local install; check_demo.sh covers the proxy's login rules. The KPI
  # check is left out too: the SCO KPI endpoint is outside what the proxy forwards; the KPI definition and
  # the counts behind it are checked inside the instance.
  invented="invented-$RANDOM$RANDOM"
  export BASKETRISK_API_USER=basketrisk-no-such-user BASKETRISK_API_PASSWORD="$invented"
  check check_lots.sh CHECK-LOTS --base "$ORIGIN/api/SC/basketrisk/v1" --no-auth-check
  check check_briefing.sh CHECK-BRIEFING --base "$ORIGIN/basketrisk" --only oracle,service,rest,sql,page,openapi,bi
  # the demo as a visitor sees it: what is served, refused and blocked (D-08, D-11)
  check check_demo.sh CHECK-DEMO --base "$ORIGIN"
else
  # inside the instance only: the HTTPS address is checked from outside by the deploy (check_demo.sh)
  check check_briefing.sh CHECK-BRIEFING --only oracle,service,sql,bi
fi

echo "DEMO-UP-OK address=$ORIGIN user=$DEMO_USER_NAME"
