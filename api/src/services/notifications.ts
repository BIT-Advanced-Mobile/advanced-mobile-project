import { readFile } from "node:fs/promises";
import { resolve } from "node:path";
import { cert, getApps, initializeApp } from "firebase-admin/app";
import { getMessaging } from "firebase-admin/messaging";
import { env } from "../config/env";
import { User } from "../models";

let messagingClient: ReturnType<typeof getMessaging> | null = null;

async function getMessagingClient() {
  if (!env.FIREBASE_SERVICE_ACCOUNT_JSON && !env.FIREBASE_SERVICE_ACCOUNT_PATH) return null;
  if (messagingClient) return messagingClient;

  const account = env.FIREBASE_SERVICE_ACCOUNT_JSON
    ? JSON.parse(env.FIREBASE_SERVICE_ACCOUNT_JSON)
    : JSON.parse(await readFile(resolve(process.cwd(), env.FIREBASE_SERVICE_ACCOUNT_PATH), "utf8"));
  const app = getApps().find((candidate) => candidate.name === "campuseats")
    ?? initializeApp({ credential: cert(account) }, "campuseats");
  messagingClient = getMessaging(app);
  return messagingClient;
}

export async function sendOrderReadyNotification(userId: string, orderId: string): Promise<void> {
  try {
    const [messaging, user] = await Promise.all([
      getMessagingClient(),
      User.findById(userId).select("fcmTokens"),
    ]);
    if (!messaging || !user?.fcmTokens?.length) return;

    const result = await messaging.sendEachForMulticast({
      tokens: user.fcmTokens,
      notification: { title: "Commande prête", body: "Votre repas est prêt" },
      android: { priority: "high" },
      data: { type: "order_status", orderId, status: "ready" },
    });

    const invalidTokens = result.responses.flatMap((response, index) => {
      const code = response.error?.code;
      return code === "messaging/invalid-registration-token" ||
        code === "messaging/registration-token-not-registered"
        ? [user.fcmTokens[index]]
        : [];
    });
    if (invalidTokens.length) {
      await User.updateOne({ _id: userId }, { $pull: { fcmTokens: { $in: invalidTokens } } });
    }
  } catch (error) {
    console.error("Echec de la notification FCM :", error);
  }
}
