#!/usr/bin/env bash
# Run the humidity scenarios of the committed answer key (data/humidity-scenarios.json) through the
# production, hour by hour, down to SCO issues, and check every hour with SQL (EVAL-01, EVAL-03).
#
#   SCO_CONTAINER=basket-risk-board-sco-1 bash scripts/run_eval.sh [--only Sxx] [--markdown FILE]
#
#   SCO_CONTAINER    required: the SCO container to evaluate on. It has no default on purpose
#   --only Sxx       run one scenario of the key
#   --markdown FILE  also write the per-hour results as a Markdown table
#
# It adds three temporary items EvalTest.* to the running SCO production (real Process and Operation
# classes through BasketRisk.TestSupport.Eval*), writes issues whose uid starts with
# BasketRisk-test-eval-, and at the end, also after a failure or Ctrl-C, removes the items, those
# issues and the evaluation state row. The BasketRisk hosts, their state and their issues are not
# touched. While it runs, the evaluation issue counts on the briefing as an open issue.
#
# Refused (nothing is changed): without SCO_CONTAINER; on the container of the development stack of the
# contest template (sco-ce-setup); on a demo, that is a compose project with a caddy service; when
# the answer key has no commit of its own or differs from the committed one.
#
# Checks after every hour, against the hour of the key: the number of evaluation issues, its status,
# severity and urgency (alert 2/2, critical 3/3), that it is still the same row (uid, row id and
# creation time) as earlier in the scenario, the actions the Operation item received, and the RH the
# Process saved (within 1e-9). The issue values are read from SC_Data.Issue by SQL of this script.
#
# Output: one "RUN-EVAL <scenario> <hour> pass|fail <observed>" line per hour (a fail line also names
# the differences), then, as the last line, RUN-EVAL-OK scenarios=<n> hours=<n> (exit 0),
# RUN-EVAL-FAIL <first scenario> <hour> (exit 1) or RUN-EVAL-REFUSED <reason> (exit 2).
# RUN-EVAL-FAIL setup - and RUN-EVAL-FAIL cleanup - (exit 1) name a step outside the scenarios.
set -uo pipefail
cd "$(dirname "$0")/.."

KEY=data/humidity-scenarios.json
ONLY=""
MARKDOWN=""
AUTHOR_CONTAINER=sco-ce-setup-sco-1
AUTHOR_PROJECT=sco-ce-setup
CLASSES="BasketRisk/TestSupport/EvalOperation.cls BasketRisk/TestSupport/EvalProcess.cls BasketRisk/TestSupport/EvalService.cls"
IN_CONTAINER=/tmp/basketrisk-eval

usage() { echo "usage: SCO_CONTAINER=<container> $0 [--only Sxx] [--markdown FILE]" >&2; exit 2; }
refuse() { echo "RUN-EVAL-REFUSED $*"; exit 2; }

while [ "$#" -gt 0 ]; do
  case "$1" in
    --only) [ "$#" -ge 2 ] || usage
            [[ "$2" =~ ^S[0-9]{2}$ ]] || usage
            ONLY="$2"; shift 2 ;;
    --markdown) [ "$#" -ge 2 ] || usage; MARKDOWN="$2"; shift 2 ;;
    *) usage ;;
  esac
done

# --- refusals, before anything is executed in a container ---------------------------------------
CONTAINER="${SCO_CONTAINER:-}"
[ -n "$CONTAINER" ] || refuse "SCO_CONTAINER is not set"
[ "$CONTAINER" != "$AUTHOR_CONTAINER" ] || refuse "$CONTAINER is the development stack of the contest template"
INFO=$(docker inspect --type container -f '{{.Name}}|{{index .Config.Labels "com.docker.compose.project"}}' "$CONTAINER" 2>/dev/null) \
  || refuse "container $CONTAINER cannot be inspected"
NAME="${INFO%%|*}"; NAME="${NAME#/}"
PROJECT="${INFO#*|}"
if [ "$NAME" = "$AUTHOR_CONTAINER" ] || [ "$PROJECT" = "$AUTHOR_PROJECT" ]; then
  refuse "$CONTAINER is the development stack of the contest template"
fi
if [ -n "$PROJECT" ]; then
  CADDY=$(docker ps -a -q --filter "label=com.docker.compose.project=$PROJECT" --filter "label=com.docker.compose.service=caddy") \
    || refuse "the services of compose project $PROJECT cannot be listed"
  [ -z "$CADDY" ] || refuse "compose project $PROJECT has a caddy service: it is a demo"
fi
KEY_COMMIT=$(git log -1 --format=%h -- "$KEY" 2>/dev/null)
[ -n "$KEY_COMMIT" ] || refuse "$KEY has no commit"
git diff --quiet HEAD -- "$KEY" 2>/dev/null || refuse "$KEY differs from its committed version"

export SCO_CONTAINER="$CONTAINER"

exec 8>/tmp/basketrisk-eval.lock
flock -n 8 || refuse "another evaluation is running"

TMP=$(mktemp -d)
DIRTY=0

# Removes everything the run added and checks that nothing is left. 0 when the instance is clean.
cleanup() {
  [ "$DIRTY" = 1 ] || return 0
  local out
  out=$(bash scripts/iris.sh \
    'do ##class(BasketRisk.TestSupport.EvalService).RemoveItems()' \
    'do ##class(BasketRisk.TestSupport.EvalService).CleanData()' \
    'set a=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) FROM SC_Data.Issue WHERE uid %STARTSWITH ?","BasketRisk-test-eval-")' \
    'set b=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) FROM Ens_Config.Item WHERE Name %STARTSWITH ?","EvalTest.")' \
    'set c=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) FROM BasketRisk_Humidity.ZoneState WHERE ZoneId = ?","EVAL-DOCK")' \
    'if a.%Next(),b.%Next(),c.%Next() { write !,"@@LEFT issues=",a.%GetData(1)," items=",b.%GetData(1)," state=",c.%GetData(1),! }' 2>&1)
  docker exec -u root "$CONTAINER" rm -rf "$IN_CONTAINER" >/dev/null 2>&1
  if printf '%s\n' "$out" | grep -q '@@REMOVE ok' && printf '%s\n' "$out" | grep -q '@@CLEAN ok' \
    && printf '%s\n' "$out" | grep -q '@@LEFT issues=0 items=0 state=0'; then
    DIRTY=0
    return 0
  fi
  echo "run_eval: cleanup incomplete, IRIS said:" >&2
  printf '%s\n' "$out" | grep '@@' >&2
  return 1
}
finish() { cleanup; rm -rf "$TMP"; }
trap finish EXIT
trap 'exit 130' INT TERM

setup_failed() { echo "run_eval: $*" >&2; cleanup; echo "RUN-EVAL-FAIL setup -"; exit 1; }

# --- setup --------------------------------------------------------------------------------------
echo "run_eval: container=$CONTAINER key=$KEY commit=$KEY_COMMIT"
# shellcheck disable=SC2086
if ! bash scripts/compile.sh $CLASSES > "$TMP/compile.log" 2>&1; then
  tail -40 "$TMP/compile.log" >&2
  setup_failed "the evaluation classes did not compile"
fi
DIRTY=1
docker exec -u root "$CONTAINER" mkdir -p "$IN_CONTAINER" || setup_failed "could not create $IN_CONTAINER"
docker cp "$KEY" "$CONTAINER:$IN_CONTAINER/humidity-scenarios.json" >/dev/null || setup_failed "could not copy the key"
docker exec -u root "$CONTAINER" chmod -R a+rX "$IN_CONTAINER" || setup_failed "could not open the key for reading"
ADD=$(bash scripts/iris.sh 'do ##class(BasketRisk.TestSupport.EvalService).AddItems()' 2>&1) \
  && printf '%s\n' "$ADD" | grep -q '@@ADD ok' \
  || { printf '%s\n' "$ADD" | grep '@@' >&2; setup_failed "the temporary items could not be added"; }

# --- scenarios ----------------------------------------------------------------------------------
python3 -I - "$KEY" "$ONLY" "$TMP/result" "$TMP/table.md" <<'PY'
import json, re, subprocess, sys

key_path, only, result_path, table_path = sys.argv[1:5]
key = json.load(open(key_path))
PREFIX = "BasketRisk-test-eval-"
UID = PREFIX + key["zone"]["id"]
LEVEL = {"alert": ("2", "2"), "critical": ("3", "3")}
NUMBER = re.compile(r"^-?[0-9]+(\.[0-9]+)?$")

scenarios = [s for s in key["scenarios"] if not only or s["id"] == only]


def done(line, code):
    open(result_path, "w").write(line + "\n")
    sys.exit(code)


if not scenarios:
    print("run_eval: %s is not a scenario of the key" % only, file=sys.stderr)
    done("RUN-EVAL-FAIL setup -", 1)


def number(value):
    text = repr(float(value))
    if not NUMBER.match(text):
        raise ValueError("not a plain number in the key: " + text)
    return text


def send(hour_text, dew, reset):
    """Sends one hour and reads back, in the same session, what it left."""
    lines = [
        'set m=##class(%SQL.Statement).%ExecDirect(,"SELECT MAX(ID) FROM Ens.MessageHeader")',
        'set mark=$select(m.%Next():+m.%GetData(1),1:0)',
        'do ##class(BasketRisk.TestSupport.EvalService).Send("%s",%s,%s,%d)'
        % (hour_text, number(key["zone"]["tempC"]), number(dew), reset),
        'set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT %ID AS id, uid, status, severity, urgency, '
        'recordCreatedTime FROM SC_Data.Issue WHERE uid %STARTSWITH ? ORDER BY uid","' + PREFIX + '")',
        'while rs.%Next() { write !,"@@ISSUE|",rs.%Get("id"),"|",rs.%Get("uid"),"|",rs.%Get("status"),"|",'
        'rs.%Get("severity"),"|",rs.%Get("urgency"),"|",rs.%Get("recordCreatedTime") }',
        'write !,"@@ISSUE-SQL|",rs.%SQLCODE,!',
        'set rq=##class(%SQL.Statement).%ExecDirect(,"SELECT r.""Action"" AS a FROM Ens.MessageHeader h '
        'JOIN BasketRisk_Issue.Request r ON r.ID = h.MessageBodyId WHERE h.ID > ? AND h.TargetConfigName = ? '
        'AND h.MessageBodyClassName = ? ORDER BY h.ID",mark,"EvalTest.Issue.Operation","BasketRisk.Issue.Request")',
        'while rq.%Next() { write !,"@@REQ|",rq.%Get("a") }',
        'write !,"@@REQ-SQL|",rq.%SQLCODE,!',
        'set st=##class(%SQL.Statement).%ExecDirect(,"SELECT LastHour, LastRh FROM BasketRisk_Humidity.ZoneState '
        'WHERE ZoneId = ?","EVAL-DOCK")',
        'if st.%Next() { write !,"@@STATE|",st.%Get("LastHour"),"|",st.%Get("LastRh"),! }',
    ]
    run = subprocess.run(["bash", "scripts/iris.sh"] + lines, capture_output=True, text=True, timeout=300)
    seen = {"sent": "", "issues": [], "requests": [], "state": None, "sql": [], "rc": run.returncode}
    for raw in run.stdout.splitlines():
        line = re.sub(r"^([A-Za-z0-9%]+>)+", "", raw)
        part = line.split("|")
        if line.startswith("@@SENT "):
            seen["sent"] = line[len("@@SENT "):]
        elif part[0] == "@@ISSUE":
            seen["issues"].append(dict(zip(("id", "uid", "status", "severity", "urgency", "created"), part[1:])))
        elif part[0] == "@@REQ":
            seen["requests"].append(part[1])
        elif part[0] == "@@STATE":
            seen["state"] = (part[1], part[2])
        elif part[0] in ("@@ISSUE-SQL", "@@REQ-SQL"):
            seen["sql"].append(int(part[1]))
    if run.returncode != 0:
        print(run.stdout + run.stderr, file=sys.stderr)
    return seen


def expected_text(h):
    if h["status"] == "none":
        text = "no issue"
    elif h["status"] == "open":
        text = "1 issue, open, %s %s/%s" % ((h["level"],) + LEVEL[h["level"]])
    else:
        text = "1 issue, closed"
    return text + ", action " + (h["action"] or "none")


def observed_text(seen, action):
    issues = seen["issues"]
    if not issues:
        text = "no issue"
    else:
        i = issues[0]
        text = "%d issue%s, %s" % (len(issues), "" if len(issues) == 1 else "s", i["status"])
        if i["status"] == "open":
            name = {v: k for k, v in LEVEL.items()}.get((i["severity"], i["urgency"]), "unknown")
            text += ", %s %s/%s" % (name, i["severity"], i["urgency"])
        text += ", row " + i["id"]
    return text + ", action " + (action or "none")


rows, first_fail, hours_sent = [], None, 0
for scenario in scenarios:
    same, actions = None, []
    for h in scenario["hours"]:
        n = h["hour"]
        hour_text = "2026-12-11T%02d:00" % n
        seen = send(hour_text, h["dew_point"], 1 if n == scenario["hours"][0]["hour"] else 0)
        hours_sent += 1
        diffs = []
        if seen["rc"] != 0:
            diffs.append("the IRIS session failed")
        if seen["sent"] != "ok":
            diffs.append("send: " + (seen["sent"] or "no answer"))
        if len(seen["sql"]) != 2 or any(code < 0 for code in seen["sql"]):
            diffs.append("SQL failed %s" % seen["sql"])
        issues = seen["issues"]
        status = issues[0]["status"] if issues else "none"
        if len(issues) != h["issues"]:
            diffs.append("issues %d expected %d" % (len(issues), h["issues"]))
        if status != h["status"]:
            diffs.append("status %s expected %s" % (status, h["status"]))
        if issues:
            i = issues[0]
            if i["uid"] != UID:
                diffs.append("uid %s expected %s" % (i["uid"], UID))
            if h["status"] == "open" and (i["severity"], i["urgency"]) != LEVEL[h["level"]]:
                diffs.append("severity/urgency %s/%s expected %s/%s"
                             % ((i["severity"], i["urgency"]) + LEVEL[h["level"]]))
            identity = (i["uid"], i["id"], i["created"])
            if not i["created"]:
                diffs.append("no creation time")
            if same is None:
                same = identity
            elif identity != same:
                diffs.append("not the same issue: %s expected %s" % (identity, same))
        sent = [a for a in seen["requests"] if a != "reset"]
        action = ",".join(sent)
        actions += sent
        if action != h["action"]:
            diffs.append("action %s expected %s" % (action or "none", h["action"] or "none"))
        rh = None
        if seen["state"] is None or seen["state"][0] != hour_text:
            diffs.append("the Process did not save this hour")
        else:
            rh = float(seen["state"][1])
            if abs(rh - h["rh"]) > 1e-9:
                diffs.append("rh %r expected %r" % (rh, h["rh"]))
        if n == scenario["hours"][-1]["hour"]:
            want = scenario["expected"]
            if actions != want["actions"]:
                diffs.append("actions %s expected %s" % (actions, want["actions"]))
            if (len(issues), status) != (want["issues"], want["final_status"]):
                diffs.append("final state %d %s expected %d %s"
                             % (len(issues), status, want["issues"], want["final_status"]))
        verdict = "fail" if diffs else "pass"
        i = issues[0] if issues else None
        observed = "issues=%d status=%s" % (len(issues), status)
        if i:
            observed += " severity=%s urgency=%s uid=%s row=%s created=%s" % (
                i["severity"], i["urgency"], i["uid"], i["id"], i["created"].replace(" ", "T"))
        observed += " action=%s rh=%s" % (action or "none", "-" if rh is None else "%.2f" % rh)
        if diffs:
            observed += " DIFF: " + "; ".join(diffs)
            first_fail = first_fail or (scenario["id"], n)
        print("RUN-EVAL %s %d %s %s" % (scenario["id"], n, verdict, observed), flush=True)
        rows.append("| %s | %s | %d | %s | %s | %s | %s | %s |" % (
            scenario["id"], scenario["sentence"], n, round(h["dew_point"], 3), "-" if rh is None else "%.2f" % rh,
            expected_text(h), observed_text(seen, action), verdict))

in_key = sum(len(s["hours"]) for s in scenarios)
if hours_sent != in_key:
    print("run_eval: %d hours sent, the key has %d" % (hours_sent, in_key), file=sys.stderr)
    done("RUN-EVAL-FAIL setup -", 1)
header = ["| Scenario | D-13 sentence | Hour | Outdoor dew point (C) | Zone RH (%) | Expected | Observed | Result |",
          "|---|---|---|---|---|---|---|---|"]
open(table_path, "w").write("\n".join(header + rows) + "\n")
if first_fail:
    done("RUN-EVAL-FAIL %s %d" % first_fail, 1)
done("RUN-EVAL-OK scenarios=%d hours=%d" % (len(scenarios), hours_sent), 0)
PY
RC=$?

LAST=$(cat "$TMP/result" 2>/dev/null)
[ -n "$LAST" ] || { LAST="RUN-EVAL-FAIL setup -"; RC=1; }

if [ -n "$MARKDOWN" ] && [ -f "$TMP/table.md" ]; then
  mkdir -p "$(dirname "$MARKDOWN")" && {
    echo "# Humidity evaluation results"
    echo
    echo "- Run (UTC): $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "- Commit: $(git rev-parse --short HEAD)$(git diff --quiet HEAD -- src scripts || echo ' with uncommitted changes')"
    echo "- Answer key commit: $KEY_COMMIT"
    echo "- Container: $CONTAINER"
    echo "- Result: $LAST"
    echo
    cat "$TMP/table.md"
  } > "$MARKDOWN" || { echo "run_eval: could not write $MARKDOWN" >&2; LAST="RUN-EVAL-FAIL setup -"; RC=1; }
fi

if ! cleanup; then
  echo "RUN-EVAL-FAIL cleanup -"
  exit 1
fi
echo "$LAST"
exit "$RC"
