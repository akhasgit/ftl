#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RUNTIME_DIR="${HERMES_HOME:-$ROOT/.hermes-runtime}"

echo "FTL Hermes local setup"
echo "Root: $ROOT"
echo "Runtime: $RUNTIME_DIR"

if ! command -v hermes >/dev/null 2>&1; then
  cat <<'MSG'

Hermes is not installed or is not on PATH.

Install Hermes with:

  curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh | bash

Then restart your shell and run:

  hermes setup --portal
  hermes doctor

MSG
  exit 1
fi

mkdir -p "$RUNTIME_DIR"

if [[ ! -f "$ROOT/.env" ]]; then
  echo "No .env found. Copy .env.example to .env and fill in local secrets before running the gateway."
fi

echo "Hermes found: $(command -v hermes)"
echo "Preparing runtime files..."
cp "$ROOT/config/config.yaml" "$RUNTIME_DIR/config.yaml"
cp "$ROOT/context/SOUL.md" "$RUNTIME_DIR/SOUL.md"

mkdir -p "$RUNTIME_DIR/skills"
cp -R "$ROOT/skills/ftl-plan" "$RUNTIME_DIR/skills/"
cp -R "$ROOT/skills/ftl-execute" "$RUNTIME_DIR/skills/"

echo "Done. Start the gateway with:"
echo "  $ROOT/scripts/start-gateway.sh"
