import { onCall, HttpsError } from "firebase-functions/v2/https";
import { logger } from "firebase-functions";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { chat, OPENAI_API_KEY } from "./openai";
import { PLAN_MODEL, FALLBACK_PLAN_MODEL } from "./config/models";
import { PLAN_SYSTEM_PROMPT } from "./prompts";

type PlanStepLite = { text: string; owner: "ai" | "user" };
type PlanModelOut = {
  steps: PlanStepLite[];
  estimatedMinutes: number;
  isComplex: boolean;
};

function stripJsonFences(s: string): string {
  return s
    .trim()
    .replace(/^```(?:json)?/i, "")
    .replace(/```\s*$/i, "")
    .trim();
}

function parsePlan(raw: string): PlanModelOut {
  const cleaned = stripJsonFences(raw);
  let obj: unknown;
  try {
    obj = JSON.parse(cleaned);
  } catch {
    // Try to grab the first {...} block.
    const m = cleaned.match(/\{[\s\S]*\}/);
    if (!m) throw new Error("Could not parse plan JSON");
    obj = JSON.parse(m[0]);
  }
  const o = obj as Partial<PlanModelOut>;
  const steps = (o.steps ?? [])
    .filter((s) => s && typeof s.text === "string")
    .map((s) => ({
      text: String(s.text).slice(0, 280),
      owner: s.owner === "user" ? "user" : "ai",
    })) as PlanStepLite[];
  if (steps.length === 0) throw new Error("Plan returned no steps");
  return {
    steps,
    estimatedMinutes: Math.max(
      5,
      Math.min(480, Math.round(Number(o.estimatedMinutes ?? 30)))
    ),
    isComplex: Boolean(o.isComplex),
  };
}

export const generatePlan = onCall(
  { secrets: [OPENAI_API_KEY], timeoutSeconds: 60, memory: "256MiB" },
  async (req) => {
    const uid = req.auth?.uid;
    const taskId = req.data?.taskId;
    if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");
    if (!taskId || typeof taskId !== "string") {
      throw new HttpsError("invalid-argument", "taskId is required.");
    }

    const db = getFirestore();
    const ref = db.collection("users").doc(uid).collection("tasks").doc(taskId);
    const snap = await ref.get();
    if (!snap.exists) throw new HttpsError("not-found", "Task not found.");
    const task = snap.data() ?? {};

    const userPrompt = [
      `Task title: ${task.title ?? ""}`,
      task.description ? `Description: ${task.description}` : null,
      task.deadline?.toDate ? `Deadline: ${task.deadline.toDate().toISOString()}` : null,
      task.estimatedMinutes ? `User estimate: ${task.estimatedMinutes} min` : null,
    ]
      .filter(Boolean)
      .join("\n");

    try {
      const { text, modelUsed } = await chat({
        model: PLAN_MODEL.value(),
        fallbackModel: FALLBACK_PLAN_MODEL,
        system: PLAN_SYSTEM_PROMPT,
        user: userPrompt,
        maxTokens: 400,
        jsonMode: true,
      });
      const parsed = parsePlan(text);

      const plan = parsed.steps.map((s, i) => ({
        id: `${Date.now()}-${i}`,
        text: s.text,
        owner: s.owner,
        done: false,
      }));

      const patch: Record<string, unknown> = {
        plan,
        isComplex: parsed.isComplex,
        aiState: "planned",
        updatedAt: FieldValue.serverTimestamp(),
        "aiExecution.planModel": modelUsed,
      };
      // Only overwrite the estimate if the user didn't provide one (i.e. it
      // still has our default of 30).
      if (!task.estimatedMinutes || task.estimatedMinutes === 30) {
        patch.estimatedMinutes = parsed.estimatedMinutes;
      }

      await ref.update(patch);
      return { ok: true, steps: plan.length };
    } catch (err) {
      logger.error("generatePlan failed", { uid, taskId, err });
      await ref.update({
        aiState: "error",
        updatedAt: FieldValue.serverTimestamp(),
      });
      throw new HttpsError("internal", "Plan generation failed.");
    }
  }
);
