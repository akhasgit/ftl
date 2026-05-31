#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ -f "$ROOT/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "$ROOT/.env"
  set +a
fi

export HERMES_HOME="${HERMES_HOME:-$ROOT/.hermes-runtime}"
export WEBHOOK_PORT="${WEBHOOK_PORT:-8644}"
export HERMES_TERMINAL_BACKEND="${HERMES_TERMINAL_BACKEND:-docker}"

if [[ -z "${WEBHOOK_SECRET:-}" ]]; then
  cat >&2 <<'MSG'
WEBHOOK_SECRET is not set.

Copy hermes/.env.example to hermes/.env and set a long random secret before
starting a network-accessible gateway.
MSG
  exit 1
fi

if ! command -v hermes >/dev/null 2>&1; then
  echo "hermes is not on PATH. Run scripts/install-local.sh for setup guidance." >&2
  exit 1
fi

mkdir -p "$HERMES_HOME/skills"
cp "$ROOT/config/config.yaml" "$HERMES_HOME/config.yaml"
cp "$ROOT/context/SOUL.md" "$HERMES_HOME/SOUL.md"
cp -R "$ROOT/skills/ftl-plan" "$HERMES_HOME/skills/"
cp -R "$ROOT/skills/ftl-execute" "$HERMES_HOME/skills/"

echo "Starting FTL Hermes gateway"
echo "HERMES_HOME=$HERMES_HOME"
echo "WEBHOOK_PORT=$WEBHOOK_PORT"
echo "HERMES_TERMINAL_BACKEND=$HERMES_TERMINAL_BACKEND"

exec hermes gateway run
