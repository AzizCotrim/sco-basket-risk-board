#!/bin/bash
# Start or switch the weather source of the humidity pipeline, then prove the SCO container can read it.
#   bash scripts/weather_up.sh                                   replay: weather-mock serves the recorded JSON
#   BASKETRISK_WEATHER_URL=https://api.open-meteo.com bash scripts/weather_up.sh    live Open-Meteo, no API key
# Brings up sco-ce-setup/docker-compose.yml plus docker-compose.basketrisk.yml, waits for the SCO
# container to be healthy, and prints WEATHER-UP-OK mode=<replay|live> hours=<n> on success.
# The first run recreates sco-ce-setup-sco-1 (the BASKETRISK_WEATHER_URL entry is new). SCO data is
# durable in sco-ce-setup/external/dur and the production autostarts, so nothing is lost; changing the
# variable later recreates the container again.
set -euo pipefail
cd "$(dirname "$0")/.."

CONTAINER=sco-ce-setup-sco-1
URL="${BASKETRISK_WEATHER_URL:-}"

fail() { echo "weather_up: $*" >&2; exit 1; }

command -v docker >/dev/null || fail "Docker is required"
[ -f sco-ce-setup/docker-compose.yml ] || fail "sco-ce-setup/ not found; run ./setup.sh first"

export BASKETRISK_WEATHER_URL="$URL"
docker compose -f sco-ce-setup/docker-compose.yml -f docker-compose.basketrisk.yml up -d \
  || fail "docker compose up failed"

# Wait for the SCO container to be healthy (up to 300 s).
status=""
for _ in $(seq 1 60); do
  status=$(docker inspect -f '{{.State.Health.Status}}' "$CONTAINER" 2>/dev/null || true)
  [ "$status" = "healthy" ] && break
  sleep 5
done
[ "$status" = "healthy" ] || fail "$CONTAINER is not healthy after 300 s (status: ${status:-unknown})"

# Read the source from INSIDE the SCO container, retrying for up to 30 s while weather-mock starts.
if [ -z "$URL" ]; then
  mode=replay
  target="http://weather-mock:8080/v1/forecast"
else
  mode=live
  target="${URL%/}/v1/forecast?latitude=0&longitude=0&hourly=temperature_2m,dew_point_2m&past_days=1&forecast_days=1"
fi

body=""
for _ in $(seq 1 6); do
  body=$(docker exec "$CONTAINER" curl -sf -m 20 "$target" 2>/dev/null) && break
  body=""
  sleep 5
done
[ -n "$body" ] || fail "$CONTAINER cannot read the weather source ($mode): $target"

printf '%s' "$body" | python3 -I -c '
import json, sys
mode = sys.argv[1]
try:
    hours = len(json.load(sys.stdin)["hourly"]["time"])
except Exception as e:
    sys.exit(f"weather_up: response is not an Open-Meteo hourly payload ({e})")
if mode == "replay" and hours != 528:
    sys.exit(f"weather_up: replay has {hours} hours, expected 528")
if mode == "live" and hours < 1:
    sys.exit("weather_up: live response has no hourly values")
print(f"WEATHER-UP-OK mode={mode} hours={hours}")
' "$mode"
