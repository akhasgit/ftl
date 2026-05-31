# FTL Execute Skill

Use this skill when Hermes receives an FTL execution request.

## Goal

Execute the AI-owned portions of an FTL task and return a concise markdown result
that can be displayed in the app. Include machine-readable metadata for the
AI-owned plan steps that were completed.

## Input

Expect a payload with some or all of these fields:

- `uid`
- `taskId`
- `title`
- `description`
- `deadline`
- `plan`: array of steps with `id`, `text`, `owner`, and `done`
- `action`

## Output

Return markdown for the user, followed by a metadata block:

```text
## Result

Useful task output goes here.

<<META:{"completedStepIds":["step-id-1","step-id-2"]}>>
```

## Rules

- Complete only steps where `owner` is `ai` and `done` is not already true.
- Do not mark user-owned steps as completed.
- If no AI-owned step can be completed, explain why and use an empty metadata
  list: `<<META:{"completedStepIds":[]}>>`.
- Keep the markdown useful in the FTL task detail screen: brief summaries,
  checklists, drafts, research notes, or next actions are preferred.
- Never expose secrets, credentials, raw environment variables, or internal
  callback configuration.
- If external side effects are requested, prefer drafting instructions or asking
  for explicit future approval unless the payload and tools clearly authorize the
  action.
