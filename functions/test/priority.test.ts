import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";

import { DEFAULT_WEIGHTS, rankTasks, resolveWeights, scoreFor } from "../src/priority.ts";

type FixtureTask = {
  id: string;
  deadlineInHours?: number;
  importance?: number;
  estimatedMinutes?: number;
  createdMinutesAgo?: number;
  expectedScore?: number;
};

// Run from functions/ (npm test). The same fixture drives ftl/test/priority_parity_test.dart, so client and server stay in step.
const fixture = JSON.parse(
  readFileSync(join(process.cwd(), "..", "shared", "priority_cases.json"), "utf8")
);
const nowMs = Date.parse(fixture.now);

function toScorable(t: FixtureTask) {
  return {
    id: t.id,
    deadlineMs: t.deadlineInHours == null ? null : nowMs + t.deadlineInHours * 3_600_000,
    importance: t.importance,
    estimatedMinutes: t.estimatedMinutes,
    createdAtMs: nowMs - (t.createdMinutesAgo ?? 0) * 60_000,
  };
}

for (const c of fixture.scoreCases as FixtureTask[]) {
  test(`score with default weights: ${c.id}`, () => {
    const score = scoreFor(toScorable(c), DEFAULT_WEIGHTS, nowMs);
    assert.ok(Math.abs(score - c.expectedScore!) < 1e-9, `${score} != ${c.expectedScore}`);
  });
}

test("score with custom weights matches fixture", () => {
  const byId = new Map((fixture.scoreCases as FixtureTask[]).map((t) => [t.id, t]));
  for (const c of fixture.customWeights.cases) {
    const score = scoreFor(toScorable(byId.get(c.id)!), fixture.customWeights.weights, nowMs);
    assert.ok(Math.abs(score - c.expectedScore) < 1e-9, `${c.id}: ${score} != ${c.expectedScore}`);
  }
});

test("rankTasks splits top 5 and backlog in fixture order", () => {
  const ranked = rankTasks(fixture.orderingCase.tasks.map(toScorable), DEFAULT_WEIGHTS, nowMs);
  const top = ranked.filter((r) => r.tier === "top5").map((r) => r.task.id);
  const backlog = ranked.filter((r) => r.tier === "backlog").map((r) => r.task.id);
  assert.deepEqual(top, fixture.orderingCase.expectedTop5);
  assert.deepEqual(backlog, fixture.orderingCase.expectedBacklog);
});

test("equal scores and deadlines go to the task created first", () => {
  const base = { deadlineMs: nowMs + 3_600_000, importance: 2, estimatedMinutes: 30 };
  const ranked = rankTasks(
    [
      { ...base, id: "newer", createdAtMs: nowMs - 1_000 },
      { ...base, id: "older", createdAtMs: nowMs - 60_000 },
    ],
    DEFAULT_WEIGHTS,
    nowMs
  );
  assert.deepEqual(ranked.map((r) => r.task.id), ["older", "newer"]);
});

test("fewer than five tasks leaves the backlog empty", () => {
  const ranked = rankTasks([{ id: "x" }, { id: "y" }], DEFAULT_WEIGHTS, nowMs);
  assert.ok(ranked.every((r) => r.tier === "top5"));
});

test("resolveWeights fills only the missing weights", () => {
  assert.deepEqual(resolveWeights(undefined), DEFAULT_WEIGHTS);
  assert.deepEqual(resolveWeights({ importance: 0.9 }), { deadline: 0.5, importance: 0.9, duration: 0.15 });
});
