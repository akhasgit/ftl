import { Server } from "@modelcontextprotocol/sdk/server/index.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import {
  CallToolRequestSchema,
  ListToolsRequestSchema,
} from "@modelcontextprotocol/sdk/types.js";
import { initializeApp, cert, type ServiceAccount } from "firebase-admin/app";
import {
  getFirestore,
  Timestamp,
  FieldValue,
} from "firebase-admin/firestore";
import { readFileSync } from "node:fs";

const credPath = process.env.GOOGLE_APPLICATION_CREDENTIALS;
if (!credPath) {
  console.error("GOOGLE_APPLICATION_CREDENTIALS env var is required");
  process.exit(1);
}

const serviceAccount = JSON.parse(
  readFileSync(credPath, "utf-8")
) as ServiceAccount;

initializeApp({ credential: cert(serviceAccount) });
const db = getFirestore();

function uidFromKey(sessionKey: string | undefined): string | null {
  if (!sessionKey) return null;
  const m = sessionKey.match(/^ftl:(.+)$/);
  return m?.[1] ?? null;
}

const server = new Server(
  { name: "ftl-firestore", version: "0.1.0" },
  { capabilities: { tools: {} } }
);

server.setRequestHandler(ListToolsRequestSchema, async () => ({
  tools: [
    {
      name: "ftl_create_task",
      description:
        "Create a task in the user's FTL task list. Use when the user asks you to remind them, add something to their todo, or mentions a task.",
      inputSchema: {
        type: "object" as const,
        properties: {
          uid: { type: "string", description: "Firebase user ID" },
          title: { type: "string", description: "Task title" },
          description: {
            type: "string",
            description: "Optional task description",
          },
          importance: {
            type: "number",
            description: "1 (low), 2 (medium), 3 (high). Default 2.",
          },
          estimatedMinutes: {
            type: "number",
            description: "Estimated time in minutes. Default 30.",
          },
        },
        required: ["uid", "title"],
      },
    },
    {
      name: "ftl_list_tasks",
      description:
        "List the user's active tasks in FTL. Use to check what they have on their plate.",
      inputSchema: {
        type: "object" as const,
        properties: {
          uid: { type: "string", description: "Firebase user ID" },
          status: {
            type: "string",
            enum: ["active", "archived"],
            description: "Filter by status. Default: active.",
          },
        },
        required: ["uid"],
      },
    },
    {
      name: "ftl_create_finance_entry",
      description:
        "Create a finance entry (income or expense). Use when the user mentions money, payments, spending, income, bills, or budgets.",
      inputSchema: {
        type: "object" as const,
        properties: {
          uid: { type: "string", description: "Firebase user ID" },
          type: {
            type: "string",
            enum: ["income", "expense"],
            description: "Entry type",
          },
          amount: { type: "number", description: "Amount (positive number)" },
          currency: {
            type: "string",
            description: "Currency code. Default: USD.",
          },
          category: {
            type: "string",
            description:
              "Category (e.g. Food, Transport, Bills, Salary, Freelance, Other)",
          },
          description: { type: "string", description: "Entry description" },
          date: {
            type: "string",
            description: "ISO date string. Default: today.",
          },
        },
        required: ["uid", "type", "amount", "category", "description"],
      },
    },
    {
      name: "ftl_list_finance",
      description:
        "List the user's finance entries. Use to check their spending or income.",
      inputSchema: {
        type: "object" as const,
        properties: {
          uid: { type: "string", description: "Firebase user ID" },
          limit: {
            type: "number",
            description: "Max entries to return. Default 20.",
          },
        },
        required: ["uid"],
      },
    },
  ],
}));

server.setRequestHandler(CallToolRequestSchema, async (request) => {
  const { name, arguments: args } = request.params;
  const a = (args ?? {}) as Record<string, unknown>;

  switch (name) {
    case "ftl_create_task": {
      const uid = a.uid as string;
      const col = db.collection("users").doc(uid).collection("tasks");
      const doc = col.doc();
      const now = Timestamp.now();
      await doc.set({
        title: a.title as string,
        description: (a.description as string) ?? null,
        importance: (a.importance as number) ?? 2,
        estimatedMinutes: (a.estimatedMinutes as number) ?? 30,
        priorityScore: 0,
        tier: "backlog",
        status: "active",
        isComplex: false,
        plan: [],
        aiOutput: null,
        aiState: "planning",
        pomodoro: { sessionsCompleted: 0, totalFocusSeconds: 0 },
        notifIds: {},
        source: "hermes",
        createdAt: now,
        updatedAt: now,
        completedAt: null,
        archivedAt: null,
      });
      return {
        content: [
          {
            type: "text",
            text: `Task "${a.title}" created (id: ${doc.id}).`,
          },
        ],
      };
    }

    case "ftl_list_tasks": {
      const uid = a.uid as string;
      const status = (a.status as string) || "active";
      const snap = await db
        .collection("users")
        .doc(uid)
        .collection("tasks")
        .where("status", "==", status)
        .orderBy("priorityScore", "desc")
        .limit(20)
        .get();
      const tasks = snap.docs.map((d) => {
        const data = d.data();
        return {
          id: d.id,
          title: data.title,
          importance: data.importance,
          tier: data.tier,
          estimatedMinutes: data.estimatedMinutes,
        };
      });
      return {
        content: [
          {
            type: "text",
            text:
              tasks.length === 0
                ? "No tasks found."
                : JSON.stringify(tasks, null, 2),
          },
        ],
      };
    }

    case "ftl_create_finance_entry": {
      const uid = a.uid as string;
      const col = db.collection("users").doc(uid).collection("finance");
      const doc = col.doc();
      const now = Timestamp.now();
      const dateStr = a.date as string | undefined;
      const date = dateStr
        ? Timestamp.fromDate(new Date(dateStr))
        : now;
      await doc.set({
        type: a.type as string,
        amount: a.amount as number,
        currency: (a.currency as string) || "USD",
        category: a.category as string,
        description: a.description as string,
        date,
        recurring: false,
        recurringInterval: null,
        source: "hermes",
        hermesSessionId: null,
        createdAt: now,
        updatedAt: null,
      });
      return {
        content: [
          {
            type: "text",
            text: `Finance entry "${a.description}" (${a.type}: $${a.amount}) created.`,
          },
        ],
      };
    }

    case "ftl_list_finance": {
      const uid = a.uid as string;
      const limit = (a.limit as number) || 20;
      const snap = await db
        .collection("users")
        .doc(uid)
        .collection("finance")
        .orderBy("date", "desc")
        .limit(limit)
        .get();
      const entries = snap.docs.map((d) => {
        const data = d.data();
        return {
          id: d.id,
          type: data.type,
          amount: data.amount,
          category: data.category,
          description: data.description,
        };
      });
      return {
        content: [
          {
            type: "text",
            text:
              entries.length === 0
                ? "No finance entries found."
                : JSON.stringify(entries, null, 2),
          },
        ],
      };
    }

    default:
      return {
        content: [{ type: "text", text: `Unknown tool: ${name}` }],
        isError: true,
      };
  }
});

async function main() {
  const transport = new StdioServerTransport();
  await server.connect(transport);
}

main().catch(console.error);
