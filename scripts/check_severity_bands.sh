#!/usr/bin/env bash
# D-01 check: which severity/urgency number does the Workbench show as worse?
#
# Creates four throwaway SCO issues (severity = urgency = 1, 2, 3, 5), reads the bands the
# Workbench read model shows for them, deletes them, and prints the mapping for the humidity
# issues. Only uids starting with BasketRisk-check- are ever created, read or deleted.
#
# Output lines (all start at column 1, all printed by this script):
#   @@CREATED <uid> isobject=<0|1> status=<http>
#   @@BAND uid=<uid> severity=<band> urgency=<band>
#   @@LEFT <n>                    throwaway issues still in SC_Data.Issue (must be 0)
#   @@SEVERITY-MAP ...            the decision line (exit 0) or "undecided" (exit 1)
#
# Usage: scripts/check_severity_bands.sh
# Environment: SCO_CONTAINER (default sco-ce-setup-sco-1), WORKBENCH_URL (default http://localhost:3000).
set -euo pipefail
cd "$(dirname "$0")/.."

CONTAINER="${SCO_CONTAINER:-sco-ce-setup-sco-1}"
WORKBENCH="${WORKBENCH_URL:-http://localhost:3000}"
PREFIX="BasketRisk-check-"
LEVELS=(1 2 3 5)
STUBS='set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()'

# Feed one-line ObjectScript commands (stdin) to the SCO terminal; print the raw output.
# Each command stays on one line (RESEARCH Pitfall 11). Fail on any IRIS error line.
iris_lines() {
  local out rc=0
  out=$({ cat; printf '%s\n' 'write !,"@@IRIS-END",!' 'halt'; } \
        | docker exec -i "$CONTAINER" iris session iris -U SC 2>&1) || rc=$?
  printf '%s\n' "$out"
  if [ "$rc" -ne 0 ]; then
    echo "check_severity_bands: docker exec failed with exit code $rc" >&2
    return 2
  fi
  if printf '%s\n' "$out" | grep -Eq '^([A-Za-z0-9%]+>)*<[A-Z][A-Z ]*>'; then
    echo "check_severity_bands: IRIS reported a runtime error (see output above)" >&2
    return 1
  fi
  if ! printf '%s\n' "$out" | grep -q '^@@IRIS-END'; then
    echo "check_severity_bands: end marker missing, the IRIS session did not finish" >&2
    return 1
  fi
}

# Delete the throwaway uids by exact uid. A uid that does not exist answers 404, which is fine.
delete_checks() {
  local n
  {
    for n in "${LEVELS[@]}"; do
      printf '%s set r=##class(SC.Core.API.Data.IssueApiImpl).DeleteIssue("%s%s")\n' \
        "$STUBS" "${PREFIX}sev-" "$n"
    done
  } | iris_lines > /dev/null
}

CLEANED=0
cleanup() {
  local rc=$?
  if [ "$CLEANED" -eq 0 ]; then
    CLEANED=1
    delete_checks || echo "check_severity_bands: cleanup failed, check SC_Data.Issue for ${PREFIX}*" >&2
  fi
  exit "$rc"
}
trap cleanup EXIT

# Leftovers of an earlier interrupted run (our prefix only).
delete_checks

# --- create ---------------------------------------------------------------------------------
CREATE_OUT=$(
  for n in "${LEVELS[@]}"; do
    body="{\"uid\":\"${PREFIX}sev-${n}\",\"description\":\"BasketRisk severity band check ${n}\",\"triggerType\":\"API\",\"impactedObjectType\":\"Product\",\"impactedObjectId\":\"PART001\",\"source\":\"BasketRisk-humidity-check\",\"severity\":${n},\"urgency\":${n}}"
    printf '%s set r=##class(SC.Core.API.Data.IssueApiImpl).CreateIssue(##class(%%DynamicObject).%%FromJSON("%s")) write "OBS create %s isobject=",$isobject(r)," status=",%%response.Status,!\n' \
      "$STUBS" "${body//\"/\"\"}" "${PREFIX}sev-${n}"
  done | iris_lines
)

for n in "${LEVELS[@]}"; do
  uid="${PREFIX}sev-${n}"
  line=$(printf '%s\n' "$CREATE_OUT" | grep -o "OBS create ${uid} isobject=[01] status=[0-9]*" | head -n1 || true)
  if [ -z "$line" ]; then
    echo "check_severity_bands: no create result for ${uid}" >&2
    printf '%s\n' "$CREATE_OUT" >&2
    exit 1
  fi
  echo "@@CREATED ${line#OBS create }"
  case "$line" in
    *"isobject=0 status=201") ;;
    *) echo "check_severity_bands: create of ${uid} did not succeed (${line})" >&2; exit 1 ;;
  esac
done

# --- read the bands from the Workbench read model ---------------------------------------------
# The token is read into a variable, never echoed, never written to disk, and handed to curl
# through a header file descriptor so it does not appear in the process list either.
TOKEN=$(curl -s "${WORKBENCH}/config.json" | python3 -I -c 'import json,sys; print(json.load(sys.stdin).get("apiToken",""))')
if [ -z "$TOKEN" ]; then
  echo "check_severity_bands: no apiToken in ${WORKBENCH}/config.json" >&2
  exit 1
fi

declare -A SEV_BAND URG_BAND
for n in "${LEVELS[@]}"; do
  uid="${PREFIX}sev-${n}"
  body=$(curl -s -H @<(printf 'Authorization: Bearer %s\n' "$TOKEN") "${WORKBENCH}/api/issues/${uid}")
  parsed=$(printf '%s' "$body" | python3 -I -c '
import json, sys
try:
    issue = json.load(sys.stdin)["issue"]
    print(issue.get("severity", "?"), issue.get("urgency", "?"))
except Exception:
    print("? ?")
')
  SEV_BAND[$n]="${parsed%% *}"
  URG_BAND[$n]="${parsed##* }"
  echo "@@BAND uid=${uid} severity=${SEV_BAND[$n]} urgency=${URG_BAND[$n]}"
done

# --- delete and count what is left ------------------------------------------------------------
delete_checks
CLEANED=1

LEFT_OUT=$(printf '%s\n' \
  'set st=##class(%SQL.Statement).%New() set sc=st.%Prepare("SELECT COUNT(*) FROM SC_Data.Issue WHERE uid %STARTSWITH ?") set rs=st.%Execute("BasketRisk-check-") set x=rs.%Next() write "OBS left ",rs.%GetData(1),!' \
  | iris_lines)
LEFT=$(printf '%s\n' "$LEFT_OUT" | grep -o 'OBS left [0-9]*' | head -n1 | awk '{print $3}' || true)
if [ -z "$LEFT" ]; then
  echo "check_severity_bands: could not read the leftover count" >&2
  printf '%s\n' "$LEFT_OUT" >&2
  exit 1
fi
echo "@@LEFT ${LEFT}"
if [ "$LEFT" != "0" ]; then
  echo "check_severity_bands: ${LEFT} throwaway issue(s) survived" >&2
  exit 1
fi

# --- decision (D-01) --------------------------------------------------------------------------
expected_sev=(Low Medium High High)
ok=1
i=0
for n in "${LEVELS[@]}"; do
  [ "${SEV_BAND[$n]}" = "${expected_sev[$i]}" ] || ok=0
  [ "${URG_BAND[$n]}" = "${expected_sev[$i]}" ] || ok=0
  i=$((i + 1))
done

if [ "$ok" -eq 1 ]; then
  echo "@@SEVERITY-MAP direction=higher-is-worse alert=2 critical=3 urgency-alert=2 urgency-critical=3"
  exit 0
fi

echo "@@SEVERITY-MAP undecided"
for n in "${LEVELS[@]}"; do
  echo "observed severity=${n} -> ${SEV_BAND[$n]}, urgency=${n} -> ${URG_BAND[$n]}"
done
exit 1
