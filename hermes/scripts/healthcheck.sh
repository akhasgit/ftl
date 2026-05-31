#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ -f "$ROOT/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "$ROOT/.env"
  set +a
fi

WEBHOOK_PORT="${WEBHOOK_PORT:-8644}"
WEBHOOK_HOST="${WEBHOOK_HOST:-localhost}"
URL="http://$WEBHOOK_HOST:$WEBHOOK_PORT/health"

echo "Checking Hermes webhook health: $URL"
curl -fsS "$URL"
echo
