import { readFile } from "node:fs/promises";
import { resolve } from "node:path";
import { cert, getApps, initializeApp } from "firebase-admin/app";
import { getMessaging } from "firebase-admin/messaging";
import { env } from "../config/env";
import { User } from "../models";

let messagingClient: ReturnType<typeof getMessaging> | null = null;

async function getMessagingClient() {
  if (!env.FIREBASE_SERVICE_ACCOUNT_PATH) return null;
  if (messagingClient) return messagingClient;

  const credentialsPath = resolve(process.cwd(), env.FIREBASE_SERVICE_ACCOUNT_PATH);
  const account = JSON.parse(await readFile(credentialsPath, "utf8"));
  const app = getApps().find((candidate) => candidate.name === "campuseats")
    ?? initializeApp({ credential: cert(account) }, "campuseats");
  messagingClient = getMessaging(app);
  return messagingClient;
}

export async function sendOrderStatusNotification(
  userId: string,
  orderId: string,
  status: "preparing" | "ready" | "collected"
): Promise<void> {
  try {
    const [messaging, user] = await Promise.all([
      getMessagingClient(),
      User.findById(userId).select("fcmTokens"),
    ]);
    if (!messaging || !user?.fcmTokens?.length) return;

    const notification = {
      preparing: { title: "Commande en preparation", body: "La cantine prepare votre commande." },
      ready: { title: "Commande prete", body: "Votre commande est prete a etre retiree." },
      collected: { title: "Commande recuperee", body: "Votre commande a ete marquee comme recuperee." },
    }[status];
    const result = await messaging.sendEachForMulticast({
      tokens: user.fcmTokens,
      notification,
      data: { type: "order_status", orderId, status },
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
