# FTL + Hermes Integration Plan

## Overview

Transform FTL from a single-screen task app into a three-tab personal assistant
powered by a Hermes agent running on a cloud VM. The Hermes agent acts as the
primary interface: users chat with it, and it automatically creates tasks and
finance entries based on the conversation.

## Current State

- Single-screen Flutter app with `HomeScreen` as `/` (task list)
- `go_router` with routes: `/login`, `/`, `/task/:id`
- No bottom navigation or tab structure
- AI is a fire-and-forget Cloud Function (`generatePlan` / `executeTask`)
- Firestore collections: `users/{uid}`, `users/{uid}/tasks/{taskId}`
- State management: `flutter_riverpod`
- Theme: warm cream palette, Fraunces/Inter, light + dark mode
- Hermes gateway scaffold already exists in `hermes/` with webhook routes,
  skills, and Docker/systemd deployment helpers

## Target State

```
+---------------------------------------------------+
|                   FTL App Bar                      |
+---------------------------------------------------+
|                                                   |
|   Tab content area                                |
|   (Hermes Chat / Tasks / Finance)                 |
|                                                   |
+---------------------------------------------------+
| [Hermes]        [Tasks]          [Finance]        |
+---------------------------------------------------+
```

Three tabs via `NavigationBar` (Material 3):

1. **Hermes** -- Chat with the agent, create sessions, view history
2. **Tasks** -- Current `HomeScreen` (top 5 + backlog + archive)
3. **Finance** -- Income/expenses/balances tracked by the agent

The Hermes agent can create tasks and finance entries as side effects of
conversation, writing them directly to Firestore via a Cloud Function callback
or MCP tool.

---

## Architecture

```
Flutter App
    |
    |-- Tab 1: Hermes Chat
    |     |
    |     +---> Cloud Function (hermesChatProxy)
    |               |
    |               +---> Hermes API Server on VM
    |                       POST /v1/chat/completions
    |                       X-Hermes-Session-Id: <session-id>
    |                       X-Hermes-Session-Key: ftl:<uid>
    |                       stream: true (SSE)
    |                     |
    |                     +---> Hermes uses MCP tools or callback to:
    |                            - Create/update tasks in Firestore
    |                            - Create/update finance entries in Firestore
    |                            - Notify user via FCM
    |
    |-- Tab 2: Tasks (existing HomeScreen, unchanged initially)
    |
    |-- Tab 3: Finance (new feature)
    |
    +-- Firestore (realtime listeners on tasks + finance collections)
```

### Why proxy through a Cloud Function?

- Firebase Auth token validates the user server-side before forwarding to Hermes
- The Flutter client never knows the Hermes VM address or API key
- Rate limiting and abuse protection stay in Firebase's control plane
- The proxy function can inject a system prompt with the user's uid so Hermes
  knows who it's acting for

### Hermes API surface used

| Endpoint | Purpose |
|----------|---------|
| `POST /v1/chat/completions` | Chat turns with `stream: true` |
| `X-Hermes-Session-Id` header | Session continuity across turns |
| `X-Hermes-Session-Key` header | Long-term memory scoped per user |
| `GET /api/sessions` | List sessions for session picker UI |
| `GET /api/sessions/{id}/messages` | Load recent messages for a session |
| `POST /api/sessions` | Create a new empty session |
| `DELETE /api/sessions/{id}` | Delete a session |

---

## Phase 1: Navigation Shell

### Changes

- **New file:** `ftl/lib/features/shell/app_shell.dart`
  - `Scaffold` with a `NavigationBar` (3 destinations: Hermes, Tasks, Finance)
  - Uses `StatefulShellRoute.indexedStack` from go_router for tab persistence

- **Modify:** `ftl/lib/router.dart`
  - Replace the flat `/` route with a `StatefulShellRoute` containing three
    branches:
    - `/hermes` -- Hermes chat (default/initial tab)
    - `/tasks` -- Current `HomeScreen` moved here
    - `/finance` -- Finance screen
  - `/task/:id` stays as a top-level push route (detail screen from tasks tab)
  - `/login` stays as-is

- **Modify:** `ftl/lib/features/home/home_screen.dart`
  - Remove the `AppBar` actions that belong in the shell (account button moves
    to the shell or stays per-tab)
  - FAB for adding tasks stays on the tasks tab only

### No Hermes connection yet

This phase is purely structural. The Hermes tab shows a placeholder.

---

## Phase 2: Hermes Chat UI

### Firestore Schema

Chat metadata is stored locally in Firestore so the app can show sessions and
recent messages without calling Hermes for every app open. Hermes remains the
source of truth for full session history.

```
users/{uid}/hermes_sessions/{sessionId}
  - hermesSessionId: string     // Hermes API session ID
  - title: string
  - createdAt: Timestamp
  - updatedAt: Timestamp

users/{uid}/hermes_sessions/{sessionId}/messages/{messageId}
  - role: "user" | "assistant"
  - content: string
  - createdAt: Timestamp
```

Only the last 10 messages per session are cached in Firestore. The full history
lives in Hermes SessionDB on the VM.

### New Flutter Files

- `ftl/lib/models/chat_message.dart` -- `ChatMessage` model
- `ftl/lib/models/chat_session.dart` -- `ChatSession` model
- `ftl/lib/services/hermes_repository.dart` -- Firestore CRUD for sessions/messages
- `ftl/lib/services/hermes_chat_service.dart` -- Calls `hermesChatProxy` Cloud Function
- `ftl/lib/providers/hermes_provider.dart` -- Riverpod providers for sessions and messages
- `ftl/lib/features/hermes/hermes_screen.dart` -- Session list + new chat button
- `ftl/lib/features/hermes/chat_screen.dart` -- Chat UI with message bubbles, input field, streaming response indicator
- `ftl/lib/features/hermes/session_tile.dart` -- List tile for session picker

### Chat Screen UX

- Message list with user bubbles (right-aligned) and assistant bubbles
  (left-aligned, rendered as markdown)
- Text input at bottom with send button
- Streaming: assistant message appears and grows token-by-token while Hermes
  responds
- Loading indicator while waiting for first token
- Long-press message to copy
- Session title auto-generated from first user message (or via Hermes)

### Session List UX

- Default view when opening the Hermes tab
- List of past sessions ordered by `updatedAt` descending
- "New Chat" FAB
- Tap a session to open `chat_screen` with the last 10 cached messages loaded
  from Firestore, then new turns go through the Cloud Function

### New Cloud Function: `hermesChatProxy`

**File:** `functions/src/hermesChatProxy.ts`

```
onCall({ timeoutSeconds: 300, memory: "512MiB" })
```

- Validates Firebase Auth
- Reads `HERMES_API_URL` and `HERMES_API_KEY` from Secret Manager
- Forwards the user message to Hermes `POST /v1/chat/completions` with:
  - `X-Hermes-Session-Id: <hermesSessionId>`
  - `X-Hermes-Session-Key: ftl:<uid>`
  - `stream: false` (initially; streaming upgrade in Phase 2b)
  - System prompt injection:
    ```
    You are FTL, a personal assistant for user {uid}.
    You have access to tools for creating tasks and finance entries.
    When the user asks you to do something that should be tracked, create
    a task or finance entry automatically.
    ```
- Returns the assistant response text to the client
- Writes both user and assistant messages to Firestore
  `users/{uid}/hermes_sessions/{sessionId}/messages/`
- Trims cached messages to the most recent 10

### Phase 2b: Streaming (optional upgrade)

Replace `hermesChatProxy` callable with an HTTPS endpoint that pipes SSE from
Hermes back to the Flutter client. The Flutter app uses an `http` or `dio`
streaming request instead of a callable.

This is a UX improvement (tokens appear as they arrive) but not required for
the core flow.

---

## Phase 3: Finance Feature

### Firestore Schema

```
users/{uid}/finance/{entryId}
  - type: "income" | "expense"
  - amount: number
  - currency: string (default "USD")
  - category: string
  - description: string
  - date: Timestamp
  - recurring: bool
  - recurringInterval: string? ("daily" | "weekly" | "monthly" | "yearly")
  - source: "user" | "hermes"
  - hermesSessionId: string?    // which chat created this, if any
  - createdAt: Timestamp
  - updatedAt: Timestamp
```

### New Flutter Files

- `ftl/lib/models/finance_entry.dart` -- `FinanceEntry` model
- `ftl/lib/services/finance_repository.dart` -- Firestore CRUD
- `ftl/lib/providers/finance_provider.dart` -- Riverpod providers
- `ftl/lib/features/finance/finance_screen.dart` -- Summary + entry list
- `ftl/lib/features/finance/add_entry_sheet.dart` -- Manual entry form
- `ftl/lib/features/finance/finance_detail.dart` -- Entry detail/edit view

### Finance Screen UX

- Top summary card: balance / total income / total expenses (current month)
- Scrollable list of entries grouped by date, newest first
- Category chips for filtering
- FAB for manual entry (same bottom sheet pattern as add task)
- Each entry shows: description, amount (green for income, red for expense),
  category, date
- Hermes-created entries show a small agent icon badge

### Firestore Rules Addition

```
match /users/{uid}/finance/{entryId} {
  allow read, create, update, delete:
    if request.auth != null && request.auth.uid == uid;
}

match /users/{uid}/hermes_sessions/{sessionId} {
  allow read, create, update, delete:
    if request.auth != null && request.auth.uid == uid;

  match /messages/{messageId} {
    allow read, create, update, delete:
      if request.auth != null && request.auth.uid == uid;
  }
}
```

---

## Phase 4: Hermes Side-Effect Tools

This is where Hermes automatically creates tasks and finance entries from chat.

### Option A: MCP Server (preferred)

Build a small MCP server that Hermes connects to. The server exposes tools:

- `ftl_create_task(title, description?, deadline?, importance?)` -- writes to
  `users/{uid}/tasks/` via Firebase Admin SDK
- `ftl_create_finance_entry(type, amount, category, description?, date?)` --
  writes to `users/{uid}/finance/`
- `ftl_list_tasks(status?)` -- reads active/archived tasks
- `ftl_list_finance(month?, category?)` -- reads finance entries

The MCP server runs alongside Hermes on the VM and uses a Firebase service
account for Firestore access.

**Files:**

- `hermes/mcp/ftl-firestore/index.ts` -- MCP server
- `hermes/mcp/ftl-firestore/package.json`
- `hermes/mcp/ftl-firestore/tsconfig.json`

### Option B: Callback Cloud Function

Hermes calls a Firebase Cloud Function (`hermesCallback`) with a signed payload
describing the side effect. Simpler but less flexible than MCP.

### Hermes Config Update

Add MCP server connection to `hermes/config/config.yaml`:

```yaml
mcp:
  servers:
    ftl-firestore:
      command: "node"
      args: ["mcp/ftl-firestore/dist/index.js"]
      env:
        GOOGLE_APPLICATION_CREDENTIALS: "/path/to/service-account.json"
```

### SOUL.md Update

Update `hermes/context/SOUL.md` to instruct the agent about when and how to
use the FTL tools:

- "When a user asks you to remind them, add something to their list, or
  mentions a task, use ftl_create_task."
- "When a user mentions money, payments, income, expenses, bills, or budgets,
  use ftl_create_finance_entry."
- "Always confirm the created item back to the user in your response."

---

## Phase 5: Polish

- Hermes-created tasks show a badge in the tasks tab indicating agent origin
- Hermes-created finance entries show agent origin
- Tapping a Hermes-created item can deep-link back to the chat session
- Session titles auto-update based on conversation content
- Notification when Hermes creates something in the background
- Error handling for Hermes VM being unreachable (graceful degradation)

---

## New Dependencies

| Package | Purpose |
|---------|---------|
| `http` or `dio` | HTTP client for streaming SSE from proxy (Phase 2b) |

No other new Flutter dependencies expected. The existing `cloud_functions`,
`cloud_firestore`, `flutter_markdown`, and `flutter_riverpod` cover the
remaining needs.

---

## Implementation Order

| Phase | What | Touches |
|-------|------|---------|
| 1 | Navigation shell (3 tabs) | `router.dart`, new `app_shell.dart`, minor `home_screen.dart` refactor |
| 2 | Hermes chat UI + proxy function | New Flutter files, new Cloud Function, Firestore schema |
| 3 | Finance feature | New Flutter files, new Firestore collection, rules update |
| 4 | Hermes side-effect tools (MCP) | `hermes/mcp/`, config updates, SOUL.md update |
| 5 | Polish and cross-linking | Badges, deep links, error states |

Each phase is independently deployable. Phase 1 can ship with placeholder tabs.
Phase 2 and 3 are independent of each other. Phase 4 requires both 2 and 3.

---

## Security Considerations

- Flutter client never has Hermes VM address or API key
- All Hermes communication goes through authenticated Cloud Functions
- `hermesChatProxy` injects uid server-side; the client cannot impersonate
- MCP server uses a Firebase service account scoped to Firestore only
- Hermes runs with Docker terminal backend for tool isolation
- HMAC-signed webhooks if callback pattern is used instead of MCP
- Rate limit the chat proxy function to prevent abuse
- Finance amounts are stored as numbers; currency formatting is client-side only
