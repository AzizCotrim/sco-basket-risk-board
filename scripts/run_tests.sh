#!/usr/bin/env bash
# Run the BasketRisk %UnitTest classes inside the SCO container (RESEARCH "Validation Architecture").
#
# Usage:
#   scripts/run_tests.sh                       # every class in src/BasketRisk/Test
#   scripts/run_tests.sh RiskTest ZoneTest     # only the named classes (short names)
#
# Application classes must be compiled first with scripts/compile.sh.
# The test files are copied into a unique tree /tmp/basketrisk-ut-<pid>/BasketRisk/Test/ because
# %UnitTest needs a directory tree under ^UnitTestRoot (Pitfall 13). When data/ exists it is
# copied to /tmp/basketrisk-data/ in the container for tests that read recorded files.
# A host lock serializes parallel plans that share the one container.
#
# Exit 0 only when the output contains "All PASSED", contains no "FAILED", and names every
# selected class BasketRisk.Test.<Name> (a guard against a vacuous pass). Otherwise 1; 2 on setup
# or docker failures.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONTAINER="${SCO_CONTAINER:-sco-ce-setup-sco-1}"
NS="${IRIS_NS:-SC}"
UT="/tmp/basketrisk-ut-$$"
TESTDIR="$ROOT/src/BasketRisk/Test"

if [ ! -d "$TESTDIR" ]; then
  echo "run_tests.sh: $TESTDIR does not exist" >&2
  exit 2
fi

NAMES=()
if [ "$#" -gt 0 ]; then
  for n in "$@"; do
    case "$n" in
      *[!A-Za-z0-9]*|"")
        echo "run_tests.sh: invalid class name: $n" >&2
        exit 2
        ;;
    esac
    if [ ! -f "$TESTDIR/$n.cls" ]; then
      echo "run_tests.sh: $TESTDIR/$n.cls does not exist" >&2
      exit 2
    fi
    NAMES+=("$n")
  done
else
  for f in "$TESTDIR"/*.cls; do
    [ -e "$f" ] || continue
    NAMES+=("$(basename "$f" .cls)")
  done
fi
if [ "${#NAMES[@]}" -eq 0 ]; then
  echo "run_tests.sh: no test classes found in $TESTDIR" >&2
  exit 2
fi

exec 9>/tmp/basketrisk-iris.lock
if ! flock -w 600 9; then
  echo "run_tests.sh: could not take /tmp/basketrisk-iris.lock within 600 s" >&2
  exit 2
fi

cleanup() { docker exec -u root "$CONTAINER" rm -rf "$UT" >/dev/null 2>&1; }
trap cleanup EXIT

cleanup
if ! docker exec -u root "$CONTAINER" mkdir -p "$UT/BasketRisk/Test"; then
  echo "run_tests.sh: could not create $UT in the container" >&2
  exit 2
fi
for n in "${NAMES[@]}"; do
  if ! docker cp "$TESTDIR/$n.cls" "$CONTAINER:$UT/BasketRisk/Test/$n.cls"; then
    echo "run_tests.sh: docker cp of $n.cls failed" >&2
    exit 2
  fi
done
if [ -d "$ROOT/data" ]; then
  docker exec -u root "$CONTAINER" mkdir -p /tmp/basketrisk-data \
    && docker cp "$ROOT/data/." "$CONTAINER:/tmp/basketrisk-data/" \
    || { echo "run_tests.sh: copying data/ failed" >&2; exit 2; }
fi

OUT=$(
  {
    printf '%s\n' "set ^UnitTestRoot=\"$UT\""
    printf '%s\n' 'do ##class(%UnitTest.Manager).RunTest("BasketRisk/Test","/nodelete")'
    printf '%s\n' 'kill ^UnitTestRoot'
    printf '%s\n' 'write !,"@@IRIS-END",!'
    printf '%s\n' 'halt'
  } | docker exec -i "$CONTAINER" iris session iris -U "$NS" 2>&1
)
DOCKER_RC=$?
printf '%s\n' "$OUT"

if [ "$DOCKER_RC" -ne 0 ]; then
  echo "run_tests.sh: docker exec failed with exit code $DOCKER_RC" >&2
  exit 2
fi

RC=0
# here-strings, not pipes: under pipefail a "grep -q" that exits early makes printf die of SIGPIPE
# and the pipeline reports failure on large outputs even when the text is there
if ! grep -q 'All PASSED' <<<"$OUT"; then
  echo "run_tests.sh: 'All PASSED' not in the output" >&2
  RC=1
fi
if grep -q 'FAILED' <<<"$OUT"; then
  echo "run_tests.sh: 'FAILED' in the output" >&2
  RC=1
fi
for n in "${NAMES[@]}"; do
  if ! grep -q "BasketRisk\.Test\.$n" <<<"$OUT"; then
    echo "run_tests.sh: BasketRisk.Test.$n not in the output (vacuous pass?)" >&2
    RC=1
  fi
done
exit "$RC"
