import rateLimit from "express-rate-limit";
import { env } from "../config/env";

const tooManyRequests = {
  success: false,
  message: "Trop de requetes. Reessayez plus tard.",
  code: "TOO_MANY_REQUESTS",
};

export const loginLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 10,
  skipSuccessfulRequests: true,
  standardHeaders: "draft-8",
  legacyHeaders: false,
  message: tooManyRequests,
});

export const registerLimiter = rateLimit({
  windowMs: 60 * 60 * 1000,
  limit: 60,
  skip: () => env.NODE_ENV === "test",
  standardHeaders: "draft-8",
  legacyHeaders: false,
  message: tooManyRequests,
});

export const globalLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 1000,
  skip: () => env.NODE_ENV === "test",
  standardHeaders: "draft-8",
  legacyHeaders: false,
  message: tooManyRequests,
});
