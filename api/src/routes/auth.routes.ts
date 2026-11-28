import { createHash, timingSafeEqual } from "node:crypto";
import { RequestHandler, Router } from "express";
import rateLimit from "express-rate-limit";
import argon2 from "argon2";
import jwt, { JwtPayload } from "jsonwebtoken";
import { z } from "zod";
import { env } from "../config/env";
import { User, UserRole } from "../models";
import { sendCreated, sendSuccess } from "../utils/apiResponse";
import { ApiError } from "../utils/ApiError";
import { validate } from "../middlewares/validate";
import { requireAuth } from "../middlewares/auth";

const router = Router();

const credentialsSchema = z.object({
  body: z.object({
    name: z.string().trim().min(2).max(120),
    email: z.string().trim().email().max(254),
    password: z.string().min(8).max(128),
    phone: z.string().trim().max(30).optional(),
  }),
});

const loginSchema = z.object({
  body: z.object({
    email: z.string().trim().email().max(254),
    password: z.string().min(1).max(128),
  }),
});

const refreshSchema = z.object({
  body: z.object({
    refreshToken: z.string().min(1),
  }),
});

const loginLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 5,
  standardHeaders: "draft-8",
  legacyHeaders: false,
  message: {
    success: false,
    message: "Trop de tentatives. Reessayez dans 15 minutes.",
    code: "TOO_MANY_REQUESTS",
  },
});

const registerLimiter = rateLimit({
  windowMs: 60 * 60 * 1000,
  limit: 10,
  standardHeaders: "draft-8",
  legacyHeaders: false,
  message: {
    success: false,
    message: "Trop de tentatives d'inscription. Reessayez plus tard.",
    code: "TOO_MANY_REQUESTS",
  },
});

type TokenPair = { accessToken: string; refreshToken: string };

function hashToken(token: string): string {
  return createHash("sha256").update(token).digest("hex");
}

function tokenMatches(token: string, expectedHash: string): boolean {
  const actual = Buffer.from(hashToken(token), "hex");
  const expected = Buffer.from(expectedHash, "hex");
  return actual.length === expected.length && timingSafeEqual(actual, expected);
}

function createTokens(userId: string, role: UserRole): TokenPair {
  const payload = { sub: userId, role };
  const accessToken = jwt.sign({ ...payload, type: "access" }, env.JWT_ACCESS_SECRET, {
    expiresIn: env.JWT_ACCESS_EXPIRES_IN as jwt.SignOptions["expiresIn"],
  });
  const refreshToken = jwt.sign({ ...payload, type: "refresh" }, env.JWT_REFRESH_SECRET, {
    expiresIn: env.JWT_REFRESH_EXPIRES_IN as jwt.SignOptions["expiresIn"],
  });
  return { accessToken, refreshToken };
}

function publicUser(user: {
  id: string;
  name: string;
  email: string;
  role: UserRole;
  phone?: string;
  createdAt?: Date;
}) {
  return {
    id: user.id,
    name: user.name,
    email: user.email,
    role: user.role,
    ...(user.phone ? { phone: user.phone } : {}),
    ...(user.createdAt ? { createdAt: user.createdAt } : {}),
  };
}

router.post(
  "/register",
  registerLimiter,
  validate(credentialsSchema),
  async (req, res) => {
    const { name, email, password, phone } = req.body as z.infer<typeof credentialsSchema>["body"];
    const passwordHash = await argon2.hash(password, { type: argon2.argon2id });
    const user = await User.create({
      name,
      email: email.toLowerCase(),
      passwordHash,
      phone,
      role: "student",
    });
    const tokens = createTokens(user.id, user.role as UserRole);
    user.refreshTokenHash = hashToken(tokens.refreshToken);
    await user.save();

    return sendCreated(res, { user: publicUser(user), ...tokens }, "Compte cree");
  }
);

router.post(
  "/login",
  loginLimiter,
  validate(loginSchema),
  async (req, res) => {
    const { email, password } = req.body as z.infer<typeof loginSchema>["body"];
    const user = await User.findOne({ email: email.toLowerCase() })
      .select("+passwordHash +refreshTokenHash");

    if (!user || !user.isActive || !(await argon2.verify(user.passwordHash, password))) {
      throw ApiError.unauthorized("Email ou mot de passe incorrect", "INVALID_CREDENTIALS");
    }

    const tokens = createTokens(user.id, user.role as UserRole);
    user.refreshTokenHash = hashToken(tokens.refreshToken);
    await user.save();

    return sendSuccess(res, { user: publicUser(user), ...tokens }, "Connexion reussie");
  }
);

router.post("/refresh", validate(refreshSchema), async (req, res) => {
  const { refreshToken } = req.body as z.infer<typeof refreshSchema>["body"];
  let payload: string | JwtPayload;
  try {
    payload = jwt.verify(refreshToken, env.JWT_REFRESH_SECRET);
  } catch {
    throw ApiError.unauthorized("Refresh token invalide ou expire", "INVALID_REFRESH_TOKEN");
  }

  if (
    typeof payload === "string" ||
    payload.type !== "refresh" ||
    typeof payload.sub !== "string"
  ) {
    throw ApiError.unauthorized("Refresh token invalide", "INVALID_REFRESH_TOKEN");
  }

  const user = await User.findById(payload.sub).select("+refreshTokenHash");
  if (!user || !user.isActive || !user.refreshTokenHash || !tokenMatches(refreshToken, user.refreshTokenHash)) {
    throw ApiError.unauthorized("Refresh token revoque ou invalide", "INVALID_REFRESH_TOKEN");
  }

  const tokens = createTokens(user.id, user.role as UserRole);
  const nextHash = hashToken(tokens.refreshToken);
  const rotation = await User.findOneAndUpdate(
    { _id: user._id, refreshTokenHash: user.refreshTokenHash, isActive: true },
    { $set: { refreshTokenHash: nextHash } },
    { new: true }
  );

  if (!rotation) {
    throw ApiError.unauthorized("Refresh token deja utilise", "INVALID_REFRESH_TOKEN");
  }

  return sendSuccess(res, tokens, "Session renouvelee");
});

router.post("/logout", requireAuth, async (_req, res) => {
  const auth = res.locals.auth as { userId: string };
  await User.updateOne({ _id: auth.userId }, { $unset: { refreshTokenHash: 1 } });
  return sendSuccess(res, null, "Deconnexion reussie");
});

router.get("/me", requireAuth, async (_req, res) => {
  const auth = res.locals.auth as { userId: string };
  const user = await User.findById(auth.userId);
  if (!user || !user.isActive) {
    throw ApiError.unauthorized("Compte inactif ou introuvable", "ACCOUNT_UNAVAILABLE");
  }
  return sendSuccess(res, publicUser(user), "Profil charge");
});

export default router;
