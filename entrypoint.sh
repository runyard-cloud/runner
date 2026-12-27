#!/bin/sh
# Maps the settings Runyard documents (RUNYARD_*) onto the core runner's (RUNNER_*) and defaults the API to
# Runyard's. A RUNNER_* value set directly wins.
set -eu
export RUNNER_API_URL="${RUNNER_API_URL:-${RUNYARD_API_URL:-https://api.runyard.cloud}}"
for name in ENROLL_TOKEN ALLOWED_IMAGES DATA_DIR MEMORY_MB SLOTS CPUS PIDS_LIMIT PULL_TIMEOUT_SECS DOCKER_SOCKET SELF_CONTAINER MACHINE_ID; do
  eval "runner=\${RUNNER_$name:-}; runyard=\${RUNYARD_$name:-}"
  if [ -z "$runner" ] && [ -n "$runyard" ]; then export "RUNNER_$name=$runyard"; fi
done
if [ -z "${RUNNER_NAME:-}" ] && [ -n "${RUNYARD_RUNNER_NAME:-}" ]; then export RUNNER_NAME="$RUNYARD_RUNNER_NAME"; fi
unset RUNYARD_ENROLL_TOKEN
if [ -z "${RUNNER_ENROLL_TOKEN:-}" ] && [ ! -f "${RUNNER_DATA_DIR:-/data}/identity.json" ]; then
  echo "Not enrolled yet. Set RUNYARD_ENROLL_TOKEN to the token from the dashboard (Runners, Enroll a runner)." >&2
  exit 1
fi
# Running Actors needs the host's Docker socket, writable by this image's unprivileged user (see README, --group-add).
if [ "${RUNNER_SLOTS:-0}" != "0" ]; then
  sock="${RUNNER_DOCKER_SOCKET:-/var/run/docker.sock}"
  if [ ! -S "$sock" ]; then
    echo "RUNYARD_SLOTS is ${RUNNER_SLOTS} but no Docker socket is mounted at $sock (add -v /var/run/docker.sock:/var/run/docker.sock)." >&2
    exit 1
  fi
  if [ ! -w "$sock" ]; then
    echo "RUNYARD_SLOTS is ${RUNNER_SLOTS} but $sock is not writable by uid $(id -u). Add --group-add \"\$(stat -c %g /var/run/docker.sock)\" to docker run." >&2
    exit 1
  fi
fi
exec node /app/dist/main.js
