import OpenAI from "openai";
import { defineSecret } from "firebase-functions/params";

export const OPENAI_API_KEY = defineSecret("OPENAI_API_KEY");

let _client: OpenAI | null = null;

export function openai(): OpenAI {
  if (_client) return _client;
  _client = new OpenAI({ apiKey: OPENAI_API_KEY.value() });
  return _client;
}

type ChatArgs = {
  model: string;
  fallbackModel: string;
  system: string;
  user: string;
  maxTokens: number;
  jsonMode?: boolean;
};

export type ChatResult = { text: string; modelUsed: string };

export async function chat({
  model,
  fallbackModel,
  system,
  user,
  maxTokens,
  jsonMode,
}: ChatArgs): Promise<ChatResult> {
  const call = async (m: string): Promise<ChatResult> => {
    const resp = await openai().chat.completions.create({
      model: m,
      messages: [
        { role: "system", content: system },
        { role: "user", content: user },
      ],
      max_tokens: maxTokens,
      temperature: 0.4,
      ...(jsonMode ? { response_format: { type: "json_object" as const } } : {}),
    });
    const text = resp.choices[0]?.message?.content ?? "";
    return { text, modelUsed: m };
  };

  try {
    return await call(model);
  } catch (err: unknown) {
    const code = (err as { code?: string; status?: number })?.code;
    const status = (err as { status?: number })?.status;
    const notFound =
      code === "model_not_found" || status === 404 || status === 400;
    if (notFound && fallbackModel && fallbackModel !== model) {
      return await call(fallbackModel);
    }
    throw err;
  }
}
