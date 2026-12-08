#!/usr/bin/env bash
set -euo pipefail
: "${PUBLIC_URL:?Set PUBLIC_URL to the deployed HTTPS origin}"
[[ "$PUBLIC_URL" == https://* ]] || { echo "HTTPS required"; exit 1; }
host="${PUBLIC_URL#https://}"; host="${host%%/*}"
getent ahosts "$host" >/dev/null
curl --fail --silent --show-error --max-time 90 "${PUBLIC_URL%/}/health"
echo
echo "HTTPS and API liveness passed; clinical readiness is NOT established."
if [[ -n "${DATABASE_URL:-}" ]]; then
  command -v psql >/dev/null
  PGCONNECT_TIMEOUT=10 psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -Atc 'SELECT 1'
else
  echo "Database connectivity not checked"; exit 1
fi
if [[ -n "${REDIS_URL:-}" ]]; then
  command -v redis-cli >/dev/null
  redis-cli -u "$REDIS_URL" ping | grep -qx PONG
else
  echo "Redis connectivity not checked"; exit 1
fi
echo "WebSocket and clinical workflow checks still required."
