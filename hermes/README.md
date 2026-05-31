# FTL Hermes Agent

This folder contains the standalone Hermes Agent setup for FTL. It is separate
from the Flutter app and Firebase Functions code. Nothing in this folder is wired
into the app yet.

## What Lives Here

- `config/config.yaml` - Hermes gateway, webhook routes, and terminal backend config
- `context/SOUL.md` - FTL-specific agent behavior and output contracts
- `skills/ftl-plan/SKILL.md` - Planning contract for future task planning
- `skills/ftl-execute/SKILL.md` - Execution contract for future task execution
- `scripts/` - Local setup, gateway start, healthcheck, and webhook test helpers
- `docker/Dockerfile` and `docker/docker-compose.yml` - Optional VM/container runner
- `systemd/hermes-ftl.service` - Example systemd unit for a cloud VM

## Boundaries

This setup deliberately does not modify:

- `../ftl/lib/`
- `../functions/src/`
- `../firebase.json`
- `../firestore.rules`
- root `.gitignore`

Future integration should route through Firebase Functions rather than having the
Flutter app call Hermes directly.

## Install Hermes

Install the Hermes CLI on your local machine or VM:

```bash
curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh | bash
```

Restart your shell, then configure a model provider:

```bash
hermes setup --portal
hermes doctor
```

## Local Setup

From this folder:

```bash
cp .env.example .env
# Edit .env and set WEBHOOK_SECRET.
./scripts/install-local.sh
```

Start the gateway:

```bash
./scripts/start-gateway.sh
```

In another terminal, check health:

```bash
./scripts/healthcheck.sh
```

Send a dummy FTL webhook payload:

```bash
./scripts/test-ftl-webhook.sh ftl-execute
```

## Webhook Routes

The starter config defines two routes:

- `ftl-plan` - Future route for turning a task into a structured plan
- `ftl-execute` - Future route for executing AI-owned task steps

Both routes currently deliver to the Hermes log. They are intended as scaffolding
for a later Firebase Functions integration.

## Future FTL Integration

The intended flow is:

```mermaid
flowchart TD
  FlutterApp[Flutter App] --> Firestore[Firestore]
  FirebaseFunctions[Firebase Functions] -->|"signed webhook"| HermesGateway[Hermes Gateway on VM]
  HermesGateway --> HermesRuntime[Hermes Runtime]
  HermesRuntime --> DockerBackend[Docker Tool Backend]
  HermesGateway -->|"callback or MCP tool"| FirebaseFunctions
  FirebaseFunctions --> Firestore
  Firestore --> FlutterApp
```

Recommended later steps:

1. Add a Firebase Function that signs and posts task payloads to
   `/webhooks/ftl-plan` or `/webhooks/ftl-execute`.
2. Add a callback Function that validates Hermes results with
   `FTL_CALLBACK_SECRET`.
3. Write task results back to Firestore using the existing FTL task fields:
   `plan`, `aiOutput`, `aiState`, and `aiExecution`.
4. Keep Flutter unchanged unless the UI needs additional Hermes-specific state.

## VM Deployment

On a VM, clone or copy the repository to a stable path such as `/opt/ftl`, then:

```bash
cd /opt/ftl/hermes
cp .env.example .env
# Edit .env with real secrets and public host settings.
./scripts/install-local.sh
./scripts/start-gateway.sh
```

For systemd, adapt `systemd/hermes-ftl.service` to your actual path and user:

```bash
sudo cp systemd/hermes-ftl.service /etc/systemd/system/hermes-ftl.service
sudo systemctl daemon-reload
sudo systemctl enable --now hermes-ftl
sudo systemctl status hermes-ftl
```

Put Caddy, nginx, or another TLS reverse proxy in front of the webhook endpoint
before exposing it publicly.

## Docker Compose

The compose file is optional:

```bash
cd docker
docker compose up --build -d
```

It builds a small Hermes gateway image, mounts only this `hermes/` folder and a
named runtime volume, and exposes the configured webhook port. It does not mount
the Flutter or Firebase Functions source by default.

## Security Notes

- Never commit `.env`.
- Use a long random `WEBHOOK_SECRET`.
- Keep Hermes behind TLS in production.
- Prefer the Docker terminal backend for internet-facing webhooks.
- Treat webhook payloads as untrusted input.
- Do not let the Flutter client call the Hermes VM directly; use Firebase
  Functions as the trust boundary.
