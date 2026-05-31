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
ROUTE="${1:-ftl-execute}"
URL="http://$WEBHOOK_HOST:$WEBHOOK_PORT/webhooks/$ROUTE"

if [[ -z "${WEBHOOK_SECRET:-}" ]]; then
  echo "WEBHOOK_SECRET is required to test a signed webhook route." >&2
  exit 1
fi

BODY='{
  "event_type": "ftl_task_test",
  "uid": "test-user",
  "taskId": "test-task-001",
  "title": "Draft a short project update",
  "description": "Create a concise status update for the FTL Hermes integration.",
  "deadline": "2026-06-01T09:00:00Z",
  "importance": 2,
  "estimatedMinutes": 30,
  "action": "execute",
  "plan": [
    {
      "id": "step-1",
      "text": "Draft a concise status update.",
      "owner": "ai",
      "done": false
    },
    {
      "id": "step-2",
      "text": "Review and send the update.",
      "owner": "user",
      "done": false
    }
  ]
}'

SIGNATURE="$(printf '%s' "$BODY" | openssl dgst -sha256 -hmac "$WEBHOOK_SECRET" -hex | awk '{print $2}')"

echo "Posting dummy FTL payload to $URL"
curl -fsS \
  -H "Content-Type: application/json" \
  -H "X-Webhook-Signature: $SIGNATURE" \
  --data "$BODY" \
  "$URL"
echo
