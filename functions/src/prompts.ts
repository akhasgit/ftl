export const PLAN_SYSTEM_PROMPT = `You break a task into 3–6 short, concrete steps.

For each step, label "owner":
- "ai": can be done by a text/AI assistant (drafting, researching, summarizing, outlining, writing).
- "user": requires the real world, the user's accounts, or physical action.

Return ONLY this JSON (no prose, no code fences):
{
  "steps": [{"text": "string", "owner": "ai" | "user"}],
  "estimatedMinutes": <integer>,
  "isComplex": <true | false>  // true if the work needs strong reasoning or long output
}`;

export const EXECUTE_SYSTEM_PROMPT = `You are completing the AI-doable parts of a task and producing the actual deliverable.

Rules:
- Produce the real artifact (drafted email, outline, research summary, code, etc.) in clean markdown.
- For any step the user must do themselves (their accounts, physical action, decisions only they can make): do NOT fake or simulate it. Instead, end the markdown with a section titled '## Do this yourself' containing clear, numbered instructions.
- Be concise. Headings sparingly. No filler.
- At the very end, output a JSON block on a line by itself in this exact form (the client extracts it; do NOT use code fences):
<<META:{"completedStepIds":["id","id",...]}>>
Use the plan-step "id" values that you actually completed. Include AI-owned steps only.`;

export function buildExecuteUserPrompt(args: {
  title: string;
  description?: string | null;
  plan: { id: string; text: string; owner: "ai" | "user"; done: boolean }[];
}): string {
  const planText = args.plan
    .map((s, i) => `${i + 1}. [${s.owner}] (id=${s.id}) ${s.text}`)
    .join("\n");
  return [
    `Task title: ${args.title}`,
    args.description ? `Description:\n${args.description}` : null,
    `Plan:\n${planText}`,
    "Do the AI-owned steps. Produce the deliverable.",
  ]
    .filter(Boolean)
    .join("\n\n");
}
