import { defineString } from "firebase-functions/params";

// Spec model IDs. Override per environment with .env or
// `firebase functions:config:set` style params. We use defineString so the
// value can be swapped without redeploying code.
//
// If the named model returns model_not_found at runtime, callers fall back
// to a known-good baseline (see openai.ts).

export const PLAN_MODEL = defineString("PLAN_MODEL", {
  default: "gpt-5.4-nano",
});

export const EXECUTE_MODEL = defineString("EXECUTE_MODEL", {
  default: "gpt-5.4-mini",
});

export const EXECUTE_MODEL_COMPLEX = defineString("EXECUTE_MODEL_COMPLEX", {
  default: "gpt-5.4",
});

// Baselines used as fallbacks if the configured model 404s.
export const FALLBACK_PLAN_MODEL = "gpt-4o-mini";
export const FALLBACK_EXECUTE_MODEL = "gpt-4o-mini";
export const FALLBACK_EXECUTE_MODEL_COMPLEX = "gpt-4o";
