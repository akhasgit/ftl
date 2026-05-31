import { onDocumentWritten } from "firebase-functions/v2/firestore";
import { logger } from "firebase-functions";
import { getFirestore, FieldValue } from "firebase-admin/firestore";

type TaskDoc = {
  id: string;
  deadline?: FirebaseFirestore.Timestamp | null;
  importance?: number;
  estimatedMinutes?: number;
  status?: string;
  tier?: string;
  priorityScore?: number;
  createdAt?: FirebaseFirestore.Timestamp;
};

type Weights = { deadline: number; importance: number; duration: number };

const DEFAULT_WEIGHTS: Weights = {
  deadline: 0.5,
  importance: 0.35,
  duration: 0.15,
};

function clamp01(v: number): number {
  return v < 0 ? 0 : v > 1 ? 1 : v;
}

function scoreFor(t: TaskDoc, w: Weights, now: Date): number {
  const dl = t.deadline?.toDate();
  let urgency = 0.3;
  if (dl) {
    const hours = (dl.getTime() - now.getTime()) / 3_600_000;
    urgency = clamp01(1 - hours / 168);
  }
  const imp = Math.min(3, Math.max(1, t.importance ?? 2));
  const impN = (imp - 1) / 2;
  const dur = t.estimatedMinutes ?? 30;
  const durN = clamp01(1 - dur / 240);
  return w.deadline * urgency + w.importance * impN + w.duration * durN;
}

const DEBOUNCE_MS = 1500;

async function rebalance(uid: string): Promise<void> {
  const db = getFirestore();
  const userRef = db.collection("users").doc(uid);
  const userSnap = await userRef.get();
  const settings = userSnap.data()?.settings as { priorityWeights?: Weights } | undefined;
  const w: Weights = {
    deadline: settings?.priorityWeights?.deadline ?? DEFAULT_WEIGHTS.deadline,
    importance: settings?.priorityWeights?.importance ?? DEFAULT_WEIGHTS.importance,
    duration: settings?.priorityWeights?.duration ?? DEFAULT_WEIGHTS.duration,
  };

  const activeSnap = await userRef
    .collection("tasks")
    .where("status", "==", "active")
    .get();
  if (activeSnap.empty) return;

  const now = new Date();
  const tasks: (TaskDoc & { ref: FirebaseFirestore.DocumentReference })[] = [];
  for (const d of activeSnap.docs) {
    tasks.push({ ...(d.data() as TaskDoc), id: d.id, ref: d.ref });
  }
  tasks.sort((a, b) => {
    const sa = scoreFor(a, w, now);
    const sb = scoreFor(b, w, now);
    if (sb !== sa) return sb - sa;
    const ad = a.deadline?.toMillis() ?? Number.MAX_SAFE_INTEGER;
    const bd = b.deadline?.toMillis() ?? Number.MAX_SAFE_INTEGER;
    return ad - bd;
  });

  const batch = db.batch();
  for (let i = 0; i < tasks.length; i++) {
    const t = tasks[i];
    const newTier = i < 5 ? "top5" : "backlog";
    const newScore = scoreFor(t, w, now);
    if (t.tier !== newTier || Math.abs((t.priorityScore ?? 0) - newScore) > 1e-4) {
      batch.update(t.ref, {
        tier: newTier,
        priorityScore: newScore,
      });
    }
  }
  // Clear the debounce marker.
  batch.update(userRef, { pendingRebalanceAt: FieldValue.delete() });
  await batch.commit();
}

export const rebalanceTiers = onDocumentWritten(
  { document: "users/{uid}/tasks/{taskId}", memory: "256MiB" },
  async (event) => {
    const uid = event.params.uid;
    const before = event.data?.before.data();
    const after = event.data?.after.data();

    // Only rebalance for changes that affect ordering or membership.
    const relevant = (a: FirebaseFirestore.DocumentData | undefined) =>
      a
        ? {
            status: a.status,
            tier: a.tier,
            deadline: a.deadline?.toMillis?.() ?? null,
            importance: a.importance,
            estimatedMinutes: a.estimatedMinutes,
          }
        : null;
    const r1 = JSON.stringify(relevant(before));
    const r2 = JSON.stringify(relevant(after));
    if (r1 === r2) return;

    const db = getFirestore();
    const userRef = db.collection("users").doc(uid);
    const now = Date.now();

    // Debounce: write a marker; only the writer that wins the race runs the
    // rebalance after the window.
    const marker = await db.runTransaction(async (tx) => {
      const snap = await tx.get(userRef);
      const last = snap.data()?.pendingRebalanceAt as
        | FirebaseFirestore.Timestamp
        | undefined;
      const lastMs = last?.toMillis() ?? 0;
      if (now - lastMs < DEBOUNCE_MS) return false;
      tx.set(
        userRef,
        { pendingRebalanceAt: FieldValue.serverTimestamp() },
        { merge: true }
      );
      return true;
    });
    if (!marker) return;

    await new Promise((r) => setTimeout(r, DEBOUNCE_MS));
    try {
      await rebalance(uid);
    } catch (err) {
      logger.error("rebalanceTiers failed", { uid, err });
    }
  }
);
