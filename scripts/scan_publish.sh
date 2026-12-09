#!/usr/bin/env bash
# Pre-publication scan of the tree (HEAD) and of the full history of every branch (D-28).
#
# Usage: bash scripts/scan_publish.sh [--repo DIR]
#
# Output, one line per finding, never the matched text (a secret must not be copied into a log):
#   SCAN-FINDING <rule> <tree|history> <file> <HEAD|commit> [commits=<n>]
# Last line: SCAN-PUBLISH-OK findings=0, or SCAN-PUBLISH-REVIEW findings=<n> with exit 1.
#
# History is not rewritten (D-28): a secret found in history is rotated, not erased.
# Only git, grep and bash are used. The patterns are written for this repository and can miss an
# unknown secret format, so the author's look at the list stays part of the gate.

set -u

usage() {
  sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
}

REPO=""
while [ $# -gt 0 ]; do
  case "$1" in
    --repo)
      [ $# -ge 2 ] || { echo "SCAN-ERROR --repo needs a directory" >&2; exit 2; }
      REPO="$2"
      shift 2
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      echo "SCAN-ERROR unknown argument: $1" >&2
      exit 2
      ;;
  esac
done
[ -n "$REPO" ] || REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

G() { git -C "$REPO" -c core.quotepath=off "$@"; }

G rev-parse --git-dir > /dev/null 2>&1 || { echo "SCAN-ERROR not a git repository: $REPO" >&2; exit 2; }
G rev-parse --verify -q HEAD > /dev/null || { echo "SCAN-ERROR the repository has no commit" >&2; exit 2; }

# Every branch, the branches of origin and the tags: what a push of this repository publishes.
HISTORY_REFS=(--branches --remotes=origin --tags)

FINDINGS=0

# finding <rule> <place> <file> <commit> [extra]
finding() {
  FINDINGS=$((FINDINGS + 1))
  echo "SCAN-FINDING $1 $2 $3 $4${5:+ $5}"
}

# scan_content <rule> <ignore-case: 0|1> <ERE> [<ERE of lines to ignore>]
# Reports each file once for HEAD, and each file once for history with the oldest commit that added
# a matching line and the number of commits that did.
scan_content() {
  local rule="$1" icase="$2" re="$3" allow="${4:-}"
  local gf=(-E) f c n
  [ "$icase" = 1 ] && gf+=(-i)

  # Tree: the files of HEAD that hold a matching line which is not allowed.
  while IFS= read -r -d '' f; do
    f="${f#HEAD:}"
    n=$(G grep -I -h "${gf[@]}" -e "$re" HEAD -- ":(literal)$f" | filter_allowed "$allow" | grep -c .)
    [ "$n" -gt 0 ] && finding "$rule" tree "$f" HEAD
  done < <(G grep -I -l -z "${gf[@]}" -e "$re" HEAD -- . 2> /dev/null)

  # History: -G picks the commits and files whose diff has a matching line; the second look keeps only
  # ADDED lines that are not allowed, so a commit that merely removed a secret is not a finding.
  local -A first=() count=()
  local order=() commit="" key
  while IFS= read -r line; do
    if [[ "$line" =~ ^@[0-9a-f]{40}$ ]]; then
      commit="${line#@}"
      continue
    fi
    [ -n "$line" ] && [ -n "$commit" ] || continue
    f="$line"
    n=$(G show --format= -U0 --no-color --no-ext-diff "$commit" -- ":(literal)$f" \
      | grep -E '^\+' | grep -Ev '^\+\+\+ ' | sed 's/^+//' \
      | grep "${gf[@]}" -e "$re" | filter_allowed "$allow" | grep -c .)
    if [ "$n" -gt 0 ]; then
      if [ -z "${first[$f]+x}" ]; then
        first[$f]="$commit"
        count[$f]=0
        order+=("$f")
      fi
      count[$f]=$((count[$f] + 1))
    fi
  done < <(G log --reverse "${HISTORY_REFS[@]}" "${gf[@]}" -G"$re" --format='@%H' --name-only 2> /dev/null)
  for key in "${order[@]}"; do
    finding "$rule" history "$key" "${first[$key]:0:12}" "commits=${count[$key]}"
  done
}

# filter_allowed <ERE>: stdin lines that the allow rule does not cover (all lines when it is empty).
filter_allowed() {
  if [ -n "$1" ]; then grep -Ev -e "$1"; else cat; fi
}

# --- rules ----------------------------------------------------------------------------------------

scan_content private-key 0 '-----BEGIN [A-Z ]*PRIVATE KEY-----'

# --- result ---------------------------------------------------------------------------------------

if [ "$FINDINGS" -eq 0 ]; then
  echo "SCAN-PUBLISH-OK findings=0"
else
  echo "SCAN-PUBLISH-REVIEW findings=$FINDINGS"
  exit 1
fi
