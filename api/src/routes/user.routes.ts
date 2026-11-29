import { Router } from "express";
import { z } from "zod";
import { User } from "../models";
import { requireAuth } from "../middlewares/auth";
import { validate } from "../middlewares/validate";
import { sendSuccess } from "../utils/apiResponse";
import { ApiError } from "../utils/ApiError";

const router = Router();
const tokenSchema = z.object({ body: z.object({ token: z.string().trim().min(20).max(4096) }) });

router.post("/me/fcm-token", requireAuth, validate(tokenSchema), async (_req, res) => {
  const { userId } = res.locals.auth as { userId: string };
  const { token } = (res.locals.validated as { body: { token: string } }).body;
  await User.updateMany(
    { _id: { $ne: userId }, fcmTokens: token },
    { $pull: { fcmTokens: token } },
  );
  const user = await User.findByIdAndUpdate(userId, { $addToSet: { fcmTokens: token } }, { new: true });
  if (!user) throw ApiError.unauthorized("Compte introuvable", "ACCOUNT_UNAVAILABLE");
  return sendSuccess(res, { registered: true }, "Jeton FCM enregistre");
});

router.delete("/me/fcm-token", requireAuth, validate(tokenSchema), async (_req, res) => {
  const { userId } = res.locals.auth as { userId: string };
  const { token } = (res.locals.validated as { body: { token: string } }).body;
  await User.updateOne({ _id: userId }, { $pull: { fcmTokens: token } });
  return sendSuccess(res, { removed: true }, "Jeton FCM supprime");
});

export default router;
