import { onSchedule } from "firebase-functions/v2/scheduler";
import { logger } from "firebase-functions";
import { getFirestore } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";

// Runs every hour; per-user opt-in via settings.notifications.dailySummary.
// A simple "morning digest" is sent at the user's local 8AM. We approximate
// "local 8AM" by storing a tzOffsetMinutes hint in the user doc when known;
// fall back to UTC 8AM otherwise. Cheap + good-enough for v1.

export const dailySummary = onSchedule(
  { schedule: "every 60 minutes", memory: "256MiB", timeoutSeconds: 540 },
  async () => {
    const db = getFirestore();
    const hourUtc = new Date().getUTCHours();
    const usersSnap = await db.collection("users").get();

    for (const u of usersSnap.docs) {
      try {
        const data = u.data();
        const prefs =
          (data.settings as { notifications?: { dailySummary?: boolean } })
            ?.notifications ?? {};
        if (!prefs.dailySummary) continue;
        const token = data.fcmToken as string | undefined;
        if (!token) continue;

        const tzOffsetMin = (data.tzOffsetMinutes as number | undefined) ?? 0;
        const localHour = (hourUtc + Math.floor(tzOffsetMin / 60) + 24) % 24;
        if (localHour !== 8) continue;

        const top5Snap = await u.ref
          .collection("tasks")
          .where("status", "==", "active")
          .where("tier", "==", "top5")
          .orderBy("priorityScore", "desc")
          .limit(5)
          .get();
        const titles = top5Snap.docs
          .map((d, i) => `${i + 1}. ${d.data().title}`)
          .join("\n");

        if (!titles) continue;
        await getMessaging().send({
          token,
          notification: {
            title: "Your top 5 today",
            body: titles,
          },
        });
      } catch (err) {
        logger.warn("dailySummary user failed", { uid: u.id, err });
      }
    }
  }
);
