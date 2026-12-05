import { onDocumentWritten } from "firebase-functions/v2/firestore";
import { logger } from "firebase-functions";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { rankTasks, resolveWeights, Weights } from "./priority";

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

const DEBOUNCE_MS = 1500;

async function rebalance(uid: string): Promise<void> {
  const db = getFirestore();
  const userRef = db.collection("users").doc(uid);
  const userSnap = await userRef.get();
  const settings = userSnap.data()?.settings as { priorityWeights?: Partial<Weights> } | undefined;
  const w = resolveWeights(settings?.priorityWeights);

  const activeSnap = await userRef
    .collection("tasks")
    .where("status", "==", "active")
    .get();
  if (activeSnap.empty) return;

  const docs = activeSnap.docs.map((d) => {
    const data = d.data() as TaskDoc;
    return {
      ref: d.ref,
      tier: data.tier,
      priorityScore: data.priorityScore,
      deadlineMs: data.deadline?.toMillis() ?? null,
      importance: data.importance,
      estimatedMinutes: data.estimatedMinutes,
      createdAtMs: data.createdAt?.toMillis(),
    };
  });

  const batch = db.batch();
  for (const { task, score, tier } of rankTasks(docs, w, Date.now())) {
    if (task.tier !== tier || Math.abs((task.priorityScore ?? 0) - score) > 1e-4) {
      batch.update(task.ref, { tier, priorityScore: score });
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
