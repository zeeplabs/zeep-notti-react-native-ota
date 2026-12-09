#!/usr/bin/env bash
# Runs a command and runs it again, up to 3 times, only when its output shows a failure to download
# dependencies (a Maven Central 429, an unresolved artifact, a dropped connection). A real test or build
# failure is not retried: it fails at once with its own output.
#
# Usage: retry-on-network-failure.sh <command> [args...]
set -uo pipefail

attempts=3
log="$(mktemp)"
trap 'rm -f "$log"' EXIT

for attempt in $(seq 1 "$attempts"); do
  if "$@" 2>&1 | tee "$log"; then
    exit 0
  fi
  status="${PIPESTATUS[0]}"
  if [ "$attempt" -eq "$attempts" ] || ! grep -qE 'status code (429|5[0-9]{2})|Could not (resolve|download|GET)|java\.io\.IOException|Read timed out|Connection (reset|refused)|Premature end of Content-Length' "$log"; then
    exit "$status"
  fi
  wait_seconds=$((attempt * 45))
  echo "::warning::Fetching dependencies failed (attempt ${attempt} of ${attempts}); retrying in ${wait_seconds}s"
  sleep "$wait_seconds"
done
