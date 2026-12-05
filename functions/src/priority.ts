/**
 * Priority scoring shared by the rebalanceTiers trigger.
 *
 * This mirrors ftl/lib/services/priority.dart so the client and the server
 * rank tasks identically. Both are tested against shared/priority_cases.json.
 */

export type Weights = { deadline: number; importance: number; duration: number };

export const DEFAULT_WEIGHTS: Weights = {
  deadline: 0.5,
  importance: 0.35,
  duration: 0.15,
};

/** The fields scoring needs, with times as epoch milliseconds. */
export type ScorableTask = {
  deadlineMs?: number | null;
  importance?: number;
  estimatedMinutes?: number;
  createdAtMs?: number;
};

const HOURS_IN_WEEK = 168;
const MAX_MINUTES = 240;
export const TOP_TIER_SIZE = 5;

function clamp01(v: number): number {
  return v < 0 ? 0 : v > 1 ? 1 : v;
}

/**
 * Score a task from 0 to 1. Urgency rises linearly over the final week before
 * the deadline (0.3 when there is none), importance 1-3 maps to 0-1, and
 * shorter tasks get a small boost so quick wins surface.
 */
export function scoreFor(t: ScorableTask, w: Weights, nowMs: number): number {
  let urgency = 0.3;
  if (t.deadlineMs != null) {
    const hours = (t.deadlineMs - nowMs) / 3_600_000;
    urgency = clamp01(1 - hours / HOURS_IN_WEEK);
  }
  const imp = Math.min(3, Math.max(1, t.importance ?? 2));
  const impN = (imp - 1) / 2;
  const durN = clamp01(1 - (t.estimatedMinutes ?? 30) / MAX_MINUTES);
  return w.deadline * urgency + w.importance * impN + w.duration * durN;
}

/**
 * Sort tasks by score, highest first. Ties go to the earlier deadline, then to
 * the task created first, matching the Flutter client.
 */
export function rankTasks<T extends ScorableTask>(
  tasks: T[],
  w: Weights,
  nowMs: number
): { task: T; score: number; tier: "top5" | "backlog" }[] {
  return tasks
    .map((task) => ({ task, score: scoreFor(task, w, nowMs) }))
    .sort((a, b) => {
      if (b.score !== a.score) return b.score - a.score;
      const ad = a.task.deadlineMs ?? Number.MAX_SAFE_INTEGER;
      const bd = b.task.deadlineMs ?? Number.MAX_SAFE_INTEGER;
      if (ad !== bd) return ad - bd;
      return (a.task.createdAtMs ?? 0) - (b.task.createdAtMs ?? 0);
    })
    .map((entry, i) => ({ ...entry, tier: i < TOP_TIER_SIZE ? "top5" : "backlog" }));
}

/** Fill any weight the user hasn't set with the default. */
export function resolveWeights(custom?: Partial<Weights>): Weights {
  return {
    deadline: custom?.deadline ?? DEFAULT_WEIGHTS.deadline,
    importance: custom?.importance ?? DEFAULT_WEIGHTS.importance,
    duration: custom?.duration ?? DEFAULT_WEIGHTS.duration,
  };
}
