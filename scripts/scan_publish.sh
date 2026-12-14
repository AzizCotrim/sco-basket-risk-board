#!/usr/bin/env bash
# Pre-publication scan of the tree (HEAD) and of the full history of every branch (D-28).
#
# Usage: bash scripts/scan_publish.sh [--repo DIR]
#
# Output, one line per finding, never the matched text (a secret must not be copied into a log):
#   SCAN-FINDING <rule> <tree|history> <file> <HEAD|commit> [commits=<n>]
#   SCAN-ACCEPTED <rule> <place> <file> <HEAD|commit>   a finding the author accepted (docs/scan-accepted.txt)
#   SCAN-IMAGE <path>                                    every tracked image, for the author's look
#   SCAN-AUTHOR <commits> <address>                      commit author addresses, public with any public repo
# Last line: SCAN-PUBLISH-OK findings=0, or SCAN-PUBLISH-REVIEW findings=<n> with exit 1.
#
# Accepted findings are listed in docs/scan-accepted.txt, one per line: rule<TAB>file<TAB>reason.
# The file column is an exact path, a directory prefix ending in "/", or "*" for every file.
# The author accepts an item only after looking at it (D-28); nothing is added there by the script.
#
# History is not rewritten (D-28): a secret found in history is rotated, not erased.
# Only git, grep and bash are used. The patterns are written for this repository and can miss an
# unknown secret format, so the author's look at the list stays part of the gate.

set -u

usage() {
  sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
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
ACCEPTED=0

# Published values that are allowed to appear anywhere: the retired demo password of deploy/demo.env, public
# on purpose until 2026-12-14 (README and Open Exchange) and still in history (D-28). Every value its line ever
# held is read from the history of the scanned repository, so none is repeated here.
ALLOW_FIXED=$(mktemp)
trap 'rm -f "$ALLOW_FIXED"' EXIT
G log "${HISTORY_REFS[@]}" -p --no-color --no-ext-diff --format= -- deploy/demo.env 2> /dev/null \
  | sed -n 's/^[+-]BASKETRISK_DEMO_PASSWORD=//p' | grep . | sort -u > "$ALLOW_FIXED"

# Accepted findings: rule<TAB>file<TAB>reason, written by the author's decision (D-28, T-06-42).
ACCEPTED_FILE="$REPO/docs/scan-accepted.txt"

# is_accepted <rule> <file>
is_accepted() {
  [ -f "$ACCEPTED_FILE" ] || return 1
  local r f _reason
  while IFS=$'\t' read -r r f _reason; do
    case "$r" in '' | '#'*) continue ;; esac
    [ "$r" = "$1" ] || continue
    if [ "$f" = "*" ] || [ "$f" = "$2" ] || { [[ "$f" == */ ]] && [[ "$2" == "$f"* ]]; }; then
      return 0
    fi
  done < "$ACCEPTED_FILE"
  return 1
}

# finding <rule> <place> <file> <commit> [extra]
finding() {
  if is_accepted "$1" "$3"; then
    ACCEPTED=$((ACCEPTED + 1))
    echo "SCAN-ACCEPTED $1 $2 $3 $4"
    return
  fi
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
    n=$(G grep -I -h -o "${gf[@]}" -e "$re" HEAD -- ":(literal)$f" | filter_allowed "$allow" | grep -c .)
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
      | grep -o "${gf[@]}" -e "$re" | filter_allowed "$allow" | grep -c .)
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

# filter_allowed <ERE>: stdin matches (one per line) that the allow rule does not cover. The allow rule is
# applied to the matched text, not to the whole line, so one allowed match does not hide another.
filter_allowed() {
  if [ -n "$1" ]; then grep -Ev -e "$1" | grep -vF -f "$ALLOW_FIXED"; else grep -vF -f "$ALLOW_FIXED"; fi
}

# --- rules ----------------------------------------------------------------------------------------

scan_content private-key 0 '-----BEGIN [A-Z ]*PRIVATE KEY-----'

scan_content token-github 0 'gh[pousr]_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{22,}'
scan_content token-aws 0 'AKIA[0-9A-Z]{16}'
# A name that says api key, secret or token, then an assignment of a long literal value. A value that
# starts with $, <, { or ( is a variable, a placeholder or a call, not a literal.
# Values that are not a literal secret, for the two rules below: a path (/opt/..., ./build/...), a shell
# default (:-SYS is the documented local login of superuser), the "..." of a documentation example, a format
# placeholder (%s), a markdown code span and the stock placeholder IRIS writes into an ini file.
NOT_LITERAL='[:=]-?[[:space:]]*["'"'"']?(SYS($|[^A-Za-z0-9])|/|[.]{1,2}/|[.]{3}|\]\]\]|%[sd]|`)'

scan_content token-generic 1 "(api[_-]?key|secret|token)[A-Za-z0-9_-]*[\"']?[[:space:]]*[:=][[:space:]]*[\"']?[A-Za-z0-9_/+=.-]{20,}" "$NOT_LITERAL"

# A password, passwd or pwd name followed by an assignment of a literal of 4 or more characters. A value
# that starts with $, <, { or ( is a variable or a placeholder, and one that is followed by ( is a call.
# The retired demo password is allowed through ALLOW_FIXED.
scan_content password 1 "(password|passwd|pwd)[A-Za-z0-9_]*[\"']?[[:space:]]*[:=][[:space:]]*[\"']?[^][:space:]\"'\$<{(,;)}]{4,}([\"'[:space:];,)}]|$)" "$NOT_LITERAL"

# IPv4 addresses other than loopback and 0.0.0.0.
scan_content ipv4 0 '(^|[^0-9.])([0-9]{1,3}[.]){3}[0-9]{1,3}($|[^0-9.])' \
  '(^|[^0-9.])(127[.]0[.]0[.]1|0[.]0[.]0[.]0)($|[^0-9.])'

# Absolute home paths of a person: /home/<user> and C:\Users\<user>. irisowner is the user inside the
# container image, not a person.
scan_content home-path 0 '(/home/[A-Za-z0-9_.-]+|[A-Za-z]:\\Users\\[A-Za-z0-9_.-]+)' \
  '(/home/irisowner|/home/(user|username|you|me|runner)([^A-Za-z0-9_.-]|$))'

# E-mail addresses, other than the reserved example domains.
scan_content email 1 '[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+([.][A-Za-z0-9-]+)*[.][A-Za-z]{2,}' \
  '@(example[.](com|org|net)|localhost)|@[A-Za-z0-9-]+[.]invalid'

# Files that .gitignore says must never be tracked, anywhere in HEAD or in history. deploy/demo.env names
# the demo account (history also holds the retired published password) and is the only .env-like file that is
# meant to be tracked.
IGNORED_RE='^(build/|dataset/|data/sensor-readings[.]csv$|[.]claude/settings[.]local[.]json$|[.]planning/state[.]json$)|[.]pbix$|(^|/)[.]env$|(^|/)[^/]*[.]env$'

scan_ignored() {
  local f c key line commit=""
  local -A first=() count=()
  local order=()
  while IFS= read -r -d '' f; do
    [ "$f" = "deploy/demo.env" ] && continue
    printf '%s\n' "$f" | grep -Eq "$IGNORED_RE" && finding ignored-file tree "$f" HEAD
  done < <(G ls-files -z)
  while IFS= read -r line; do
    if [[ "$line" =~ ^@[0-9a-f]{40}$ ]]; then
      commit="${line#@}"
      continue
    fi
    [ -n "$line" ] && [ -n "$commit" ] || continue
    [ "$line" = "deploy/demo.env" ] && continue
    printf '%s\n' "$line" | grep -Eq "$IGNORED_RE" || continue
    if [ -z "${first[$line]+x}" ]; then
      first[$line]="$commit"
      count[$line]=0
      order+=("$line")
    fi
    count[$line]=$((count[$line] + 1))
  done < <(G log --reverse "${HISTORY_REFS[@]}" --diff-filter=AM --format='@%H' --name-only 2> /dev/null)
  for key in "${order[@]}"; do
    finding ignored-file history "$key" "${first[$key]:0:12}" "commits=${count[$key]}"
  done
}
scan_ignored

# --- for the author's look ------------------------------------------------------------------------

# Every tracked image: a screenshot can show a name, an address or a token that no pattern finds.
while IFS= read -r -d '' f; do
  case "${f,,}" in
    *.png | *.jpg | *.jpeg | *.gif | *.svg | *.webp | *.ico | *.bmp | *.tif | *.tiff) echo "SCAN-IMAGE $f" ;;
  esac
done < <(G ls-files -z)

# Commit author addresses are public with any public repo. Counted here for the author's awareness;
# they are not findings.
G log "${HISTORY_REFS[@]}" --format='%ae' | sort | uniq -c | sort -rn | while read -r n addr; do
  echo "SCAN-AUTHOR $n $addr"
done

# --- result ---------------------------------------------------------------------------------------

if [ "$FINDINGS" -eq 0 ]; then
  echo "SCAN-PUBLISH-OK findings=0 accepted=$ACCEPTED"
else
  echo "SCAN-PUBLISH-REVIEW findings=$FINDINGS accepted=$ACCEPTED"
  exit 1
fi
