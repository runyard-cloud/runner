#!/bin/sh
# Maps the settings Runyard documents (RUNYARD_*) onto the core runner's (RUNNER_*) and defaults the API to
# Runyard's. A RUNNER_* value set directly wins.
set -eu
export RUNNER_API_URL="${RUNNER_API_URL:-${RUNYARD_API_URL:-https://api.runyard.cloud}}"
for name in ENROLL_TOKEN ALLOWED_IMAGES DATA_DIR MEMORY_MB; do
  eval "runner=\${RUNNER_$name:-}; runyard=\${RUNYARD_$name:-}"
  if [ -z "$runner" ] && [ -n "$runyard" ]; then export "RUNNER_$name=$runyard"; fi
done
if [ -z "${RUNNER_NAME:-}" ] && [ -n "${RUNYARD_RUNNER_NAME:-}" ]; then export RUNNER_NAME="$RUNYARD_RUNNER_NAME"; fi
unset RUNYARD_ENROLL_TOKEN
if [ -z "${RUNNER_ENROLL_TOKEN:-}" ] && [ ! -f "${RUNNER_DATA_DIR:-/data}/identity.json" ]; then
  echo "Not enrolled yet. Set RUNYARD_ENROLL_TOKEN to the token from the dashboard (Runners, Enroll a runner)." >&2
  exit 1
fi
exec node /app/dist/main.js
