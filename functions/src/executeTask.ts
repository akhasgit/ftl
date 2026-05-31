import { onDocumentUpdated } from "firebase-functions/v2/firestore";
import { onCall, HttpsError } from "firebase-functions/v2/https";
import { logger } from "firebase-functions";
import { createHash } from "node:crypto";
import { getFirestore, FieldValue, Timestamp } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";
import { chat, OPENAI_API_KEY } from "./openai";
import {
  EXECUTE_MODEL,
  EXECUTE_MODEL_COMPLEX,
  FALLBACK_EXECUTE_MODEL,
  FALLBACK_EXECUTE_MODEL_COMPLEX,
} from "./config/models";
import { EXECUTE_SYSTEM_PROMPT, buildExecuteUserPrompt } from "./prompts";

type PlanStep = {
  id: string;
  text: string;
  owner: "ai" | "user";
  done: boolean;
};

function inputHash(t: Record<string, unknown>): string {
  const plan = (t.plan as PlanStep[] | undefined) ?? [];
  const seed = JSON.stringify({
    title: t.title ?? "",
    description: t.description ?? "",
    plan: plan.map((s) => ({ id: s.id, text: s.text, owner: s.owner })),
    isComplex: !!t.isComplex,
  });
  return createHash("sha1").update(seed).digest("hex");
}

function extractCompletedStepIds(output: string): {
  body: string;
  completedIds: string[];
} {
  const m = output.match(/<<META:(\{[\s\S]*?\})>>/);
  if (!m) return { body: output.trim(), completedIds: [] };
  let ids: string[] = [];
  try {
    const parsed = JSON.parse(m[1]) as { completedStepIds?: string[] };
    ids = Array.isArray(parsed.completedStepIds) ? parsed.completedStepIds : [];
  } catch {
    ids = [];
  }
  const body = output.replace(m[0], "").trimEnd();
  return { body, completedIds: ids };
}

async function notifyAiReady(
  uid: string,
  taskId: string,
  title: string
): Promise<void> {
  const db = getFirestore();
  const userSnap = await db.collection("users").doc(uid).get();
  const u = userSnap.data() ?? {};
  const token = u.fcmToken as string | undefined;
  const prefs =
    (u.settings as { notifications?: { aiDone?: boolean } } | undefined)
      ?.notifications ?? {};
  if (!token || prefs.aiDone === false) return;
  try {
    await getMessaging().send({
      token,
      notification: { title: "AI ready", body: title },
      data: { taskId },
    });
  } catch (err) {
    logger.warn("FCM send failed", { uid, taskId, err });
  }
}

async function runExecution(
  uid: string,
  taskId: string
): Promise<void> {
  const db = getFirestore();
  const ref = db
    .collection("users")
    .doc(uid)
    .collection("tasks")
    .doc(taskId);

  const before = await ref.get();
  if (!before.exists) return;
  const data = before.data() ?? {};
  const hash = inputHash(data);

  // Idempotency / dedupe: if a prior successful run used the same input, skip.
  const exec = (data.aiExecution as { hash?: string; status?: string } | undefined) ?? {};
  if (exec.hash === hash && exec.status === "done") {
    logger.info("executeTask skipped (input unchanged)", { uid, taskId });
    return;
  }

  // Transactional flip to running.
  const runId = createHash("sha1")
    .update(`${taskId}-${Date.now()}`)
    .digest("hex")
    .slice(0, 12);

  const claimed = await db.runTransaction(async (tx) => {
    const cur = await tx.get(ref);
    const e =
      (cur.data()?.aiExecution as { status?: string } | undefined) ?? {};
    if (e.status === "running") return false;
    tx.update(ref, {
      aiState: "executing",
      "aiExecution.status": "running",
      "aiExecution.runId": runId,
      "aiExecution.startedAt": Timestamp.now(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    return true;
  });
  if (!claimed) {
    logger.info("executeTask already running", { uid, taskId });
    return;
  }

  try {
    const plan = ((data.plan as PlanStep[]) ?? []).map((s) => ({
      ...s,
      done: !!s.done,
    }));
    const isComplex = !!data.isComplex;
    const model = isComplex ? EXECUTE_MODEL_COMPLEX.value() : EXECUTE_MODEL.value();
    const fallback = isComplex
      ? FALLBACK_EXECUTE_MODEL_COMPLEX
      : FALLBACK_EXECUTE_MODEL;

    const { text, modelUsed } = await chat({
      model,
      fallbackModel: fallback,
      system: EXECUTE_SYSTEM_PROMPT,
      user: buildExecuteUserPrompt({
        title: (data.title as string) ?? "",
        description: data.description as string | null | undefined,
        plan,
      }),
      maxTokens: 1500,
    });

    const { body, completedIds } = extractCompletedStepIds(text);
    const updatedPlan = plan.map((s) =>
      s.owner === "ai" && completedIds.includes(s.id) ? { ...s, done: true } : s
    );

    await ref.update({
      aiOutput: body,
      plan: updatedPlan,
      aiState: "executed",
      "aiExecution.status": "done",
      "aiExecution.hash": hash,
      "aiExecution.model": modelUsed,
      "aiExecution.completedAt": Timestamp.now(),
      updatedAt: FieldValue.serverTimestamp(),
    });

    await notifyAiReady(uid, taskId, (data.title as string) ?? "Task");
  } catch (err) {
    logger.error("executeTask failed", { uid, taskId, err });
    await ref.update({
      aiState: "error",
      "aiExecution.status": "error",
      updatedAt: FieldValue.serverTimestamp(),
    });
  }
}

export const executeTask = onDocumentUpdated(
  {
    document: "users/{uid}/tasks/{taskId}",
    secrets: [OPENAI_API_KEY],
    timeoutSeconds: 300,
    memory: "512MiB",
  },
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) return;

    const enteredTop5 =
      before.tier !== "top5" && after.tier === "top5";
    const isActive = after.status !== "archived";
    const notRunning =
      after.aiState !== "executing" && after.aiState !== "executed";

    if (!(enteredTop5 && isActive && notRunning)) return;
    await runExecution(event.params.uid, event.params.taskId);
  }
);

// Callable retry surface for the "Retry" button in the UI.
export const retryExecution = onCall(
  { secrets: [OPENAI_API_KEY], timeoutSeconds: 300, memory: "512MiB" },
  async (req) => {
    const uid = req.auth?.uid;
    const taskId = req.data?.taskId;
    if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");
    if (!taskId || typeof taskId !== "string") {
      throw new HttpsError("invalid-argument", "taskId is required.");
    }
    // Reset the dedupe hash so re-execution proceeds even if inputs unchanged.
    const db = getFirestore();
    const ref = db.collection("users").doc(uid).collection("tasks").doc(taskId);
    await ref.update({
      aiState: "executing",
      "aiExecution.status": "running",
      "aiExecution.hash": FieldValue.delete(),
    });
    await runExecution(uid, taskId);
    return { ok: true };
  }
);
