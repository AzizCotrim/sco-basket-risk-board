#!/usr/bin/env bash
# Install the pinned IPM (zpm) into namespace SC of the SCO container (PKG-06). The mandatory image
# ships without it.
#
# Usage:
#   bash scripts/install_ipm.sh
#   SCO_CONTAINER=<name> bash scripts/install_ipm.sh
#
# The installer is downloaded over HTTPS from the InterSystems community registry into
# build/download/ and is used only when its size and sha256 are the ones below. A cached file that
# matches is not downloaded again. IPM 0.10.7 already in SC: nothing is downloaded or loaded.
# A host lock serializes the work on the one container.
#
# This script changes two things outside of IPM itself, and prints both:
#   1. The image maps the routines %IPM.* of namespace SC to the IRISSYS database, which holds no
#      IPM. The installer keeps an existing mapping, so its routines are not found and it fails with
#      ERROR #5770 ('zpm' not found). Only when the mapping is exactly that leftover (it points to
#      IRISSYS and IRISSYS holds no %IPM routine or class), it is pointed to the routine database of
#      SC, which is what the manifest of the installer declares. No other mapping is touched.
#   2. IPM analytics, which the installer turns on, is turned off right after the install. An IPM
#      this script did not install keeps its own setting. The installer itself runs with analytics on.
#
# Output: the IRIS lines, then "INSTALL-IPM-OK version=0.10.7" (with " skipped" when it was already
# there, exit 0) or "INSTALL-IPM-FAIL <reason>" (exit 1; 2 when the lock cannot be taken).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

export SCO_CONTAINER="${SCO_CONTAINER:-sco-ce-setup-sco-1}"
export IRIS_NS=SC
VERSION=0.10.7
URL="https://pm.community.intersystems.com/packages/zpm/$VERSION/installer"
SIZE=1535310
SHA256=4c458edbf0de0c61042bc3cf1fe6623e08dc3252a3a8f7e042c098419cc81996
FILE="build/download/zpm-$VERSION.xml"
TARGET="/tmp/zpm-$VERSION.xml"
# set in SC while an install of this script still has analytics to turn off
PENDING='^BasketRisk.InstallIPM'

fail() { echo "INSTALL-IPM-FAIL $*"; exit 1; }

# The version of IPM in SC, or "none". Asks the class first: without IPM it does not exist.
ipm_version() {
  local out
  out=$(bash scripts/iris.sh \
    'set v="" if ##class(%Dictionary.CompiledClass).%ExistsId("%IPM.Storage.Module") { set m=##class(%IPM.Storage.Module).NameOpen("zpm") set:$isobject(m) v=m.VersionString }' \
    'write !,"@@IPM-VERSION ",$select(v="":"none",1:v),!') || { printf '%s\n' "$out" >&2; return 1; }
  sed -n 's/^@@IPM-VERSION \(.*\)$/\1/p' <<<"$out"
}

# 0 only for a file with the pinned size and sha256.
pinned() {
  [ -f "$1" ] && [ "$(stat -c %s "$1")" = "$SIZE" ] && sha256sum --status -c <<<"$SHA256  $1"
}

# Change 1 of the header. Leaves any other state of the mapping alone.
redirect_leftover_mapping() {
  local out line
  out=$(IRIS_NS=%SYS bash scripts/iris.sh \
    'set sc=##class(Config.Databases).Get("IRISSYS",.db),sys="^^"_$get(db("Directory"))' \
    'set found=($extract($order(^|sys|rOBJ("%IPM.")),1,5)="%IPM.")||($extract($order(^|sys|ROUTINE("%IPM.")),1,5)="%IPM.")||($extract($order(^|sys|oddDEF("%IPM.")),1,5)="%IPM.")' \
    'kill map,ns,new set has=##class(Config.MapRoutines).Exists("SC","%IPM.*"),state="absent"' \
    'if has { set sc=##class(Config.MapRoutines).Get("SC","%IPM.*",.map),state="kept database="_$get(map("Database")) }' \
    'if $system.Status.IsOK(sc),has,'\''found,$zconvert($get(map("Database")),"U")="IRISSYS" { set sc=##class(Config.Namespaces).Get("SC",.ns),new("Database")=$get(ns("Routines")) set:$system.Status.IsOK(sc) sc=##class(Config.MapRoutines).Modify("SC","%IPM.*",.new),state="redirected from=IRISSYS to="_new("Database") }' \
    'write !,$select($system.Status.IsOK(sc):"@@IPM-MAPPING "_state,1:"@@IPM-MAPPING-ERROR "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  ")),!') \
    || { printf '%s\n' "$out" >&2; fail "could not check the %IPM routine mapping"; }
  line=$(grep -m 1 '^@@IPM-MAPPING' <<<"$out") || { printf '%s\n' "$out" >&2; fail "no result for the %IPM routine mapping"; }
  case "$line" in
    '@@IPM-MAPPING-ERROR '*) fail "$line" ;;
    '@@IPM-MAPPING redirected '*)
      echo "install_ipm.sh: changed one mapping of the image: routines %IPM.* of namespace SC pointed to IRISSYS, which holds no IPM (${line#@@IPM-MAPPING redirected })" ;;
    *) echo "install_ipm.sh: %IPM routine mapping of namespace SC not changed (${line#@@IPM-MAPPING })" ;;
  esac
}

# Change 2 of the header: set analytics to 0 and read the setting back before dropping the marker.
analytics_off() {
  local out
  out=$(bash scripts/iris.sh \
    'zpm "config set analytics 0"' \
    'set v=##class(%IPM.Repo.UniversalSettings).GetAnalyticsAvailable()' \
    "write !,\"@@IPM-ANALYTICS \",v,! kill:v=0 $PENDING") \
    || { printf '%s\n' "$out" >&2; fail "could not turn IPM analytics off"; }
  grep -qx '@@IPM-ANALYTICS 0' <<<"$out" \
    || { printf '%s\n' "$out" >&2; fail "IPM analytics is not off after the config command"; }
  echo "install_ipm.sh: IPM analytics turned off (setting read back: 0)"
}

# 0 when an earlier run installed IPM and stopped before analytics was off.
analytics_pending() {
  local out
  out=$(bash scripts/iris.sh "write !,\"@@IPM-PENDING \",+\$data($PENDING),!") \
    || { printf '%s\n' "$out" >&2; fail "could not read the install marker"; }
  grep -qx '@@IPM-PENDING 1' <<<"$out"
}

command -v docker >/dev/null || fail "Docker is required"
exec 9>/tmp/basketrisk-iris.lock
if ! flock -w 600 9; then
  echo "INSTALL-IPM-FAIL could not take /tmp/basketrisk-iris.lock within 600 s"
  exit 2
fi

have=$(ipm_version) || fail "could not read the IPM version in $SCO_CONTAINER"
if [ "$have" = "$VERSION" ]; then
  if analytics_pending; then analytics_off; fi
  echo "INSTALL-IPM-OK version=$VERSION skipped"
  exit 0
fi
[ "$have" = none ] || fail "SC already has IPM $have; this install expects $VERSION and does not replace it"

if ! pinned "$FILE"; then
  mkdir -p "$(dirname "$FILE")"
  curl -fsSL --proto '=https' --proto-redir '=https' --retry 3 --max-time 300 -o "$FILE.part" "$URL" \
    || fail "could not download $URL"
  pinned "$FILE.part" || fail "checksum: $URL is not the file of $SIZE bytes with sha256 $SHA256"
  mv -f "$FILE.part" "$FILE"
fi

redirect_leftover_mapping

docker cp "$FILE" "$SCO_CONTAINER:$TARGET" || fail "docker cp of $FILE failed"
docker exec -u root "$SCO_CONTAINER" chmod a+r "$TARGET" || fail "could not open $TARGET to IRIS"
rc=0
bash scripts/iris.sh "set $PENDING=1" "do \$system.OBJ.Load(\"$TARGET\",\"ck\")" || rc=$?
[ "$rc" -eq 0 ] || fail "loading the installer failed (iris.sh exit $rc)"

have=$(ipm_version) || fail "could not read the IPM version after the load"
[ "$have" = "$VERSION" ] || fail "IPM version after the load is $have"
analytics_off
echo "INSTALL-IPM-OK version=$VERSION"
