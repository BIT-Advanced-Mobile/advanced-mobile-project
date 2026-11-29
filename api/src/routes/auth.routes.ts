import { createHash, timingSafeEqual } from "node:crypto";
import { Router } from "express";
import argon2 from "argon2";
import jwt, { JwtPayload } from "jsonwebtoken";
import { z } from "zod";
import { env } from "../config/env";
import { User, UserRole } from "../models";
import { sendCreated, sendSuccess } from "../utils/apiResponse";
import { ApiError } from "../utils/ApiError";
import { validate } from "../middlewares/validate";
import { requireAuth } from "../middlewares/auth";
import { randomUUID } from "node:crypto";
import { loginLimiter, registerLimiter } from "../middlewares/rateLimit";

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
const logoutSchema = z.object({ body: z.object({ refreshToken: z.string().min(1).optional() }).optional() });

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
    jwtid: randomUUID(),
  });
  const refreshToken = jwt.sign({ ...payload, type: "refresh" }, env.JWT_REFRESH_SECRET, {
    expiresIn: env.JWT_REFRESH_EXPIRES_IN as jwt.SignOptions["expiresIn"],
    jwtid: randomUUID(),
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

const dummyPasswordHash = argon2.hash("CampusEats-invalid-user-password", { type: argon2.argon2id });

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
    await User.updateOne(
      { _id: user._id },
      { $push: { refreshTokenHashes: { $each: [hashToken(tokens.refreshToken)], $slice: -5 } } },
    );

    return sendCreated(res, { user: publicUser(user), ...tokens }, "Compte cree");
  }
);

router.post(
  "/login",
  loginLimiter,
  validate(loginSchema),
  async (req, res) => {
    const { email, password } = req.body as z.infer<typeof loginSchema>["body"];
    const user = await User.findOne({ email: email.toLowerCase() }).select("+passwordHash");
    const passwordMatches = await argon2.verify(user?.passwordHash ?? await dummyPasswordHash, password);

    if (!user || !user.isActive || !passwordMatches) {
      throw ApiError.unauthorized("Email ou mot de passe incorrect", "INVALID_CREDENTIALS");
    }

    const tokens = createTokens(user.id, user.role as UserRole);
    await User.updateOne(
      { _id: user._id },
      { $push: { refreshTokenHashes: { $each: [hashToken(tokens.refreshToken)], $slice: -5 } } },
    );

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

  const user = await User.findById(payload.sub).select("+refreshTokenHashes");
  const oldHash = hashToken(refreshToken);
  if (!user || !user.isActive || !user.refreshTokenHashes?.some((hash: string) => tokenMatches(refreshToken, hash))) {
    throw ApiError.unauthorized("Refresh token revoque ou invalide", "INVALID_REFRESH_TOKEN");
  }

  const tokens = createTokens(user.id, user.role as UserRole);
  const nextHash = hashToken(tokens.refreshToken);
  const rotation = await User.updateOne(
    { _id: user._id, refreshTokenHashes: oldHash, isActive: true },
    { $set: { "refreshTokenHashes.$": nextHash } },
  );

  if (rotation.modifiedCount !== 1) {
    throw ApiError.unauthorized("Refresh token deja utilise", "INVALID_REFRESH_TOKEN");
  }

  return sendSuccess(res, tokens, "Session renouvelee");
});

router.post("/logout", requireAuth, validate(logoutSchema), async (_req, res) => {
  const auth = res.locals.auth as { userId: string };
  const { refreshToken } = (res.locals.validated as z.infer<typeof logoutSchema>).body ?? {};
  if (refreshToken) {
    await User.updateOne({ _id: auth.userId }, { $pull: { refreshTokenHashes: hashToken(refreshToken) } });
  } else {
    await User.updateOne({ _id: auth.userId }, { $set: { refreshTokenHashes: [] } });
  }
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
