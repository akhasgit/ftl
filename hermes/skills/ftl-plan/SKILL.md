# FTL Plan Skill

Use this skill when Hermes receives an FTL planning request.

## Goal

Convert a task payload into a small, actionable plan that FTL can store on a
task document. The output must be machine-readable JSON because the future
Firebase integration will parse it before writing to Firestore.

## Input

Expect a payload with some or all of these fields:

- `uid`
- `taskId`
- `title`
- `description`
- `deadline`
- `estimatedMinutes`
- `importance`

## Output

Return only JSON. Do not wrap it in markdown fences.

```json
{
  "steps": [
    {
      "text": "Clear action-oriented step, 280 characters or fewer.",
      "owner": "ai"
    }
  ],
  "estimatedMinutes": 30,
  "isComplex": false
}
```

## Rules

- Use `owner: "ai"` only for steps an autonomous agent can reasonably complete
  from the provided context and available tools.
- Use `owner: "user"` for steps requiring private judgment, physical action,
  credentials, purchases, or approval.
- Keep most plans between 3 and 7 steps.
- `estimatedMinutes` must be an integer between 5 and 480.
- `isComplex` should be `true` when the task needs multiple phases, research,
  tool use, or significant ambiguity handling.
- Do not include secrets or private infrastructure details in step text.
