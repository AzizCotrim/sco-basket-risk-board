#!/usr/bin/env bash
# Download the CrunchCo dataset at a pinned commit, check every file and remap the headers (PKG-01).
#
# Usage:
#   bash scripts/fetch_dataset.sh                          # download, verify, remap into build/sco-data
#   bash scripts/fetch_dataset.sh --verify DIR MANIFEST    # check only: DIR against a sha256 manifest
#
# Source: github.com/isc-chlangle/sc-developer-contest-setup at the commit below, only its dataset/
# folder. Every CSV must have the sha256 listed in data/dataset.sha256 and the folder must hold exactly
# the listed files. A download that already verifies in build/download/dataset is not repeated.
# build/sco-data receives the files with SC_Data column names (scripts/remap_dataset.py); the CSV files
# directly in it are replaced, its subfolders are left alone. Nothing outside build/ is written.
#
# Output: the last line is "FETCH-DATASET-OK files=17 commit=<short>" or, in --verify mode,
# "FETCH-DATASET-VERIFY-OK files=<n>" (exit 0); "FETCH-DATASET-FAIL <file or reason>" (exit 1).
set -euo pipefail

SHA=90f15b90705043aab2cd79092db925acc3604a62
ARCHIVE_URL="https://codeload.github.com/isc-chlangle/sc-developer-contest-setup/tar.gz/$SHA"
MEMBER="sc-developer-contest-setup-$SHA/dataset"
MANIFEST=data/dataset.sha256
DOWNLOAD=build/download
OUTDIR=build/sco-data
FILES=17

fail() { echo "FETCH-DATASET-FAIL $*"; exit 1; }

# DIR MANIFEST: sets COUNT and returns 0, or sets BAD to the first problem and returns 1.
check_dir() {
  local dir=$1 manifest listed present extra missing report
  manifest=$(realpath -e -- "$2" 2>/dev/null) || { BAD="manifest not found: $2"; return 1; }
  [ -d "$dir" ] || { BAD="not a directory: $dir"; return 1; }
  # plain names only, so no line can point outside DIR
  if grep -Evq '^[0-9a-f]{64}  [A-Za-z]+\.csv$' "$manifest" || ! [ -s "$manifest" ]; then
    BAD="manifest has a line that is not '<sha256>  <name>.csv': $2"
    return 1
  fi
  listed=$(sed 's/^[0-9a-f]*  //' "$manifest" | LC_ALL=C sort)
  present=$(find "$dir" -maxdepth 1 -name '*.csv' -printf '%f\n' | LC_ALL=C sort)
  extra=$(LC_ALL=C comm -23 <(printf '%s\n' "$present") <(printf '%s\n' "$listed") | sed -n '/./{p;q}')
  [ -z "$extra" ] || { BAD="$extra is not in the manifest"; return 1; }
  missing=$(LC_ALL=C comm -13 <(printf '%s\n' "$present") <(printf '%s\n' "$listed") | sed -n '/./{p;q}')
  [ -z "$missing" ] || { BAD="$missing is missing"; return 1; }
  if ! report=$(cd "$dir" && LC_ALL=C sha256sum --check --strict --quiet "$manifest" 2>/dev/null); then
    BAD="$(sed -n 's/: FAILED.*$//p' <<<"$report" | sed -n '1p') does not match its sha256"
    return 1
  fi
  COUNT=$(grep -c . "$manifest")
}

if [ "${1:-}" = "--verify" ]; then
  [ "$#" -eq 3 ] || fail "usage: fetch_dataset.sh --verify DIR MANIFEST"
  check_dir "$2" "$3" || fail "$BAD"
  echo "FETCH-DATASET-VERIFY-OK files=$COUNT"
  exit 0
fi
[ "$#" -eq 0 ] || fail "unknown argument: $1"

cd "$(dirname "${BASH_SOURCE[0]}")/.."
for tool in curl tar sha256sum python3; do
  command -v "$tool" >/dev/null || fail "$tool is required"
done

if check_dir "$DOWNLOAD/dataset" "$MANIFEST"; then
  echo "dataset already downloaded and verified in $DOWNLOAD/dataset"
else
  rm -rf "$DOWNLOAD/dataset" "$DOWNLOAD/dataset.tar.gz"
  mkdir -p "$DOWNLOAD"
  curl -fsSL --proto =https --proto-redir =https --max-time 300 -o "$DOWNLOAD/dataset.tar.gz" "$ARCHIVE_URL" \
    || fail "download failed: $ARCHIVE_URL"
  tar -xzf "$DOWNLOAD/dataset.tar.gz" -C "$DOWNLOAD" --strip-components=1 "$MEMBER" \
    || fail "the archive has no $MEMBER"
  check_dir "$DOWNLOAD/dataset" "$MANIFEST" || fail "$BAD"
fi
[ "$COUNT" -eq "$FILES" ] || fail "$MANIFEST lists $COUNT files, expected $FILES"

mkdir -p "$OUTDIR"
rm -f "$OUTDIR"/*.csv
python3 -I scripts/remap_dataset.py "$DOWNLOAD/dataset" "$OUTDIR" || fail "header remap failed"
remapped=$(find "$OUTDIR" -maxdepth 1 -name '*.csv' | grep -c . || true)
[ "$remapped" -eq "$FILES" ] || fail "$OUTDIR holds $remapped CSV files, expected $FILES"

echo "FETCH-DATASET-OK files=$FILES commit=${SHA:0:7}"
