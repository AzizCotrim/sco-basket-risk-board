#!/usr/bin/env bash
# Run ObjectScript lines in namespace SC of the SCO container and fail loudly.
#
# Usage:
#   scripts/iris.sh 'write 1+1,!' 'write $zv,!'     # one ObjectScript line per argument
#   echo 'write 1,!' | scripts/iris.sh              # no arguments: lines are read from stdin
#
# One command per line: iris session in line mode breaks multi-line { } blocks
# (RESEARCH Pitfall 11). Put any real logic into a class method and call it here.
#
# Environment: IRIS_NS (default SC), SCO_CONTAINER (default sco-ce-setup-sco-1).
# Exit codes: 0 ok; 1 an IRIS error line (starts with <NAME>) or the end marker is missing;
#             2 the docker call itself failed.
set -uo pipefail

NS="${IRIS_NS:-SC}"
CONTAINER="${SCO_CONTAINER:-sco-ce-setup-sco-1}"

if [ "$#" -gt 0 ]; then
  LINES=$(printf '%s\n' "$@")
else
  LINES=$(cat)
fi

OUT=$(
  {
    printf '%s\n' "$LINES"
    printf '%s\n' 'write !,"@@IRIS-END",!'
    printf '%s\n' 'halt'
  } | docker exec -i "$CONTAINER" iris session iris -U "$NS" 2>&1
)
DOCKER_RC=$?

printf '%s\n' "$OUT"

if [ "$DOCKER_RC" -ne 0 ]; then
  echo "iris.sh: docker exec failed with exit code $DOCKER_RC" >&2
  if printf '%s\n' "$OUT" | grep -q 'No such container'; then
    echo "hint: export SCO_CONTAINER=<your sco container>, for example basket-risk-board-sco-1" >&2
  fi
  exit 2
fi

# The prompt (for example "SC>") can sit in front of an error name on the same line.
if printf '%s\n' "$OUT" | grep -Eq '^([A-Za-z0-9%]+>)*<[A-Z][A-Z ]*>'; then
  echo "iris.sh: IRIS reported a runtime error (see the line above starting with <NAME>)" >&2
  exit 1
fi

if ! printf '%s\n' "$OUT" | grep -q '^@@IRIS-END'; then
  echo "iris.sh: end marker @@IRIS-END missing, the session did not finish" >&2
  exit 1
fi

exit 0
