#!/usr/bin/env bash
# Load and compile BasketRisk classes from src/ into namespace SC of the SCO container.
#
# Usage:
#   scripts/compile.sh                                   # whole src/ tree
#   scripts/compile.sh BasketRisk/Humidity/Zones.cls     # one class (path relative to src/)
#   scripts/compile.sh BasketRisk/Humidity               # one directory, recursive
#
# src/ is not mounted in the container, so it is copied first (CLAUDE.md "Commands").
# src/BasketRiskFront/ is left out: its package must be mapped to another database before it is
# compiled, which scripts/setup_briefing.sh does.
# A host lock serializes parallel plans that share the one container.
# Prints the full IRIS output and ends with "@@COMPILE-ERRORS=<n>".
# Exit 0 only when the error count is 0, the marker is present, no line contains "ERROR #"
# and no IRIS runtime error line (<NAME>) appears. Otherwise 1; 2 on a docker failure.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONTAINER="${SCO_CONTAINER:-sco-ce-setup-sco-1}"
NS="${IRIS_NS:-SC}"
DIR="/tmp/basketrisk-src-$$"

if [ ! -d "$ROOT/src" ]; then
  echo "compile.sh: $ROOT/src does not exist" >&2
  exit 2
fi

# Never let an argument leave src/ (paths are interpolated into ObjectScript).
for a in "$@"; do
  case "$a" in
    /*|*..*|*\"*|*\$*|*\`*|*\;*)
      echo "compile.sh: invalid path argument: $a" >&2
      exit 2
      ;;
  esac
  case "$a" in
    BasketRiskFront*)
      echo "compile.sh: $a is compiled by scripts/setup_briefing.sh" >&2
      exit 2
      ;;
  esac
  if [ ! -e "$ROOT/src/$a" ]; then
    echo "compile.sh: src/$a does not exist" >&2
    exit 2
  fi
done

exec 9>/tmp/basketrisk-iris.lock
if ! flock -w 600 9; then
  echo "compile.sh: could not take /tmp/basketrisk-iris.lock within 600 s" >&2
  exit 2
fi

cleanup() { docker exec -u root "$CONTAINER" rm -rf "$DIR" >/dev/null 2>&1; }
trap cleanup EXIT

cleanup
if ! docker cp "$ROOT/src/." "$CONTAINER:$DIR"; then
  echo "compile.sh: docker cp failed" >&2
  exit 2
fi
if ! docker exec -u root "$CONTAINER" rm -rf "$DIR/BasketRiskFront"; then
  echo "compile.sh: could not leave BasketRiskFront out of the copy" >&2
  exit 2
fi

LINES=()
if [ "$#" -eq 0 ]; then
  LINES+=("kill e1 do \$system.OBJ.LoadDir(\"$DIR\",\"ck\",.e1,1)")
  LINES+=('write !,"@@COMPILE-ERRORS=",+$get(e1),!')
else
  n=0
  sum=""
  for a in "$@"; do
    n=$((n + 1))
    if [ -d "$ROOT/src/$a" ]; then
      LINES+=("kill e$n do \$system.OBJ.LoadDir(\"$DIR/$a\",\"ck\",.e$n,1)")
    else
      LINES+=("kill e$n do \$system.OBJ.Load(\"$DIR/$a\",\"ck\",.e$n)")
    fi
    sum="$sum+\$get(e$n)"
  done
  LINES+=("write !,\"@@COMPILE-ERRORS=\",0$sum,!")
fi
LINES+=('write !,"@@IRIS-END",!' 'halt')

OUT=$(printf '%s\n' "${LINES[@]}" | docker exec -i "$CONTAINER" iris session iris -U "$NS" 2>&1)
DOCKER_RC=$?
printf '%s\n' "$OUT"

if [ "$DOCKER_RC" -ne 0 ]; then
  echo "compile.sh: docker exec failed with exit code $DOCKER_RC" >&2
  exit 2
fi

COUNT=$(printf '%s\n' "$OUT" | sed -n 's/^@@COMPILE-ERRORS=\([0-9][0-9]*\)$/\1/p' | tail -n 1)
if [ -z "$COUNT" ]; then
  echo "compile.sh: @@COMPILE-ERRORS marker missing" >&2
  exit 1
fi
if [ "$COUNT" -ne 0 ]; then
  echo "compile.sh: $COUNT compile error(s)" >&2
  exit 1
fi
if printf '%s\n' "$OUT" | grep -q 'ERROR #'; then
  echo "compile.sh: output contains ERROR #" >&2
  exit 1
fi
if printf '%s\n' "$OUT" | grep -Eq '^([A-Za-z0-9%]+>)*<[A-Z][A-Z ]*>'; then
  echo "compile.sh: IRIS runtime error line in the output" >&2
  exit 1
fi
exit 0
