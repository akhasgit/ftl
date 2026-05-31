# FTL

A priority-ordered AI todo app built with Flutter and Firebase. FTL helps you focus on what matters most — tasks are ranked by urgency and impact, with AI-powered planning and execution through Hermes.

## Features

- **Priority-ranked tasks** — Top 5 focus list and backlog, with server-side tier rebalancing
- **AI planning & execution** — Cloud Functions call OpenAI to generate plans and run AI-owned task steps
- **Hermes chat** — Conversational agent tab backed by a Hermes gateway proxy
- **Finance tracking** — Simple income/expense log alongside your tasks
- **Push notifications** — Deadline reminders via FCM and local notifications
- **Auth** — Anonymous, Google, and Sign in with Apple

## Project structure

```
ftl/
├── ftl/              Flutter app (iOS, Android, macOS)
├── functions/        Firebase Cloud Functions (Node.js 20)
├── hermes/           Hermes agent config, skills, and deploy scripts
├── firestore.rules   Firestore security rules
└── SETUP.md          One-time Firebase & OpenAI setup guide
```

## Tech stack

| Layer | Stack |
|-------|-------|
| Client | Flutter, Riverpod, go_router |
| Backend | Firebase (Auth, Firestore, Functions, FCM, App Check) |
| AI | OpenAI via Cloud Functions; Hermes agent for chat |
| Theme | Fraunces + Inter, light/dark warm cream palette |

## Getting started

1. Clone the repo and open the Flutter project:

   ```sh
   git clone https://github.com/akhasgit/ftl.git
   cd ftl/ftl
   flutter pub get
   ```

2. Follow **[SETUP.md](./SETUP.md)** to wire Firebase, OpenAI, and Hermes. The app ships with placeholder Firebase config — run `flutterfire configure` before launching.

3. Run the app:

   ```sh
   flutter run
   ```

## Cloud Functions

Five functions live in `functions/src/`:

| Function | Purpose |
|----------|---------|
| `generatePlan` | Turn a task into a structured AI plan |
| `executeTask` | Run AI-owned execution steps |
| `rebalanceTiers` | Recompute task priority tiers |
| `dailySummary` | Scheduled daily digest |
| `hermesChatProxy` | Proxy chat requests to the Hermes API |

Deploy with:

```sh
cd functions && npm install
firebase deploy --only functions
```

## Hermes agent

The `hermes/` folder contains a standalone Hermes gateway setup — config, skills, MCP server, and VM/Docker deploy scripts. See [hermes/README.md](./hermes/README.md) for local setup and integration details.

## License

Private — not licensed for redistribution.
