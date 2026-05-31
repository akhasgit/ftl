import { onCall, HttpsError } from "firebase-functions/v2/https";
import { logger } from "firebase-functions";
import { defineSecret } from "firebase-functions/params";

const HERMES_API_URL = defineSecret("HERMES_API_URL");
const HERMES_API_KEY = defineSecret("HERMES_API_KEY");

const SYSTEM_PROMPT = `You are FTL, a personal AI assistant.
You help the user manage tasks, track finances, plan their day, and answer questions.

When the user asks you to do something that should be tracked as a task, mention that
you would create a task for them (task creation tools will be available in a future update).

When the user mentions money, payments, income, expenses, or budgets, mention that
you would track that as a finance entry (finance tools will be available in a future update).

Be concise, helpful, and proactive. Use markdown for formatting when appropriate.`;

export const hermesChatProxy = onCall(
  {
    secrets: [HERMES_API_URL, HERMES_API_KEY],
    timeoutSeconds: 300,
    memory: "512MiB",
  },
  async (req) => {
    const uid = req.auth?.uid;
    if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");

    const message = req.data?.message;
    if (!message || typeof message !== "string") {
      throw new HttpsError("invalid-argument", "message is required.");
    }

    const hermesSessionId = req.data?.hermesSessionId as string | undefined;
    const apiUrl = HERMES_API_URL.value();
    const apiKey = HERMES_API_KEY.value();

    if (!apiUrl) {
      throw new HttpsError(
        "failed-precondition",
        "HERMES_API_URL is not configured."
      );
    }

    const headers: Record<string, string> = {
      "Content-Type": "application/json",
      Authorization: `Bearer ${apiKey}`,
      "X-Hermes-Session-Key": `ftl:${uid}`,
    };
    if (hermesSessionId) {
      headers["X-Hermes-Session-Id"] = hermesSessionId;
    }

    try {
      const resp = await fetch(`${apiUrl}/v1/chat/completions`, {
        method: "POST",
        headers,
        body: JSON.stringify({
          model: "hermes-agent",
          messages: [
            { role: "system", content: SYSTEM_PROMPT },
            { role: "user", content: message },
          ],
          stream: false,
        }),
      });

      if (!resp.ok) {
        const body = await resp.text();
        logger.error("Hermes API error", {
          status: resp.status,
          body: body.slice(0, 500),
        });
        throw new HttpsError("internal", "Hermes API returned an error.");
      }

      const data = (await resp.json()) as {
        choices?: { message?: { content?: string } }[];
      };
      const responseSessionId = resp.headers.get("x-hermes-session-id");
      const content = data.choices?.[0]?.message?.content ?? "";

      return {
        response: content,
        hermesSessionId: responseSessionId || hermesSessionId || null,
      };
    } catch (err) {
      if (err instanceof HttpsError) throw err;
      logger.error("hermesChatProxy failed", { uid, err });
      throw new HttpsError("internal", "Failed to contact Hermes agent.");
    }
  }
);
