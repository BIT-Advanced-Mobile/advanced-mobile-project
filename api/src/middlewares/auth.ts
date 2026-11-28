import { RequestHandler } from "express";
import jwt, { JwtPayload } from "jsonwebtoken";
import { env } from "../config/env";
import { User, UserRole } from "../models";
import { ApiError } from "../utils/ApiError";

export type AuthContext = { userId: string; role: UserRole };

const roles: UserRole[] = ["student", "staff", "admin"];

export const requireAuth: RequestHandler = async (req, res, next) => {
  const authorization = req.header("authorization");
  const [scheme, token] = authorization?.split(" ") ?? [];

  if (scheme?.toLowerCase() !== "bearer" || !token) {
    return next(ApiError.unauthorized("Jeton d'acces requis", "ACCESS_TOKEN_REQUIRED"));
  }

  let payload: string | JwtPayload;
  try {
    payload = jwt.verify(token, env.JWT_ACCESS_SECRET);
  } catch {
    return next(ApiError.unauthorized("Jeton d'acces invalide ou expire", "INVALID_ACCESS_TOKEN"));
  }

  if (
    typeof payload === "string" ||
    payload.type !== "access" ||
    typeof payload.sub !== "string" ||
    !roles.includes(payload.role as UserRole)
  ) {
    return next(ApiError.unauthorized("Jeton d'acces invalide", "INVALID_ACCESS_TOKEN"));
  }

  const user = await User.findById(payload.sub).select("role isActive");
  if (!user || !user.isActive) {
    return next(ApiError.unauthorized("Compte inactif ou introuvable", "ACCOUNT_UNAVAILABLE"));
  }
  res.locals.auth = { userId: user.id, role: user.role as UserRole } satisfies AuthContext;
  return next();
};

export function requireRole(...allowedRoles: UserRole[]): RequestHandler {
  return (_req, res, next) => {
    const auth = res.locals.auth as AuthContext | undefined;
    if (!auth) return next(ApiError.unauthorized());
    if (!allowedRoles.includes(auth.role)) {
      return next(ApiError.forbidden("Role insuffisant", "INSUFFICIENT_ROLE"));
    }
    return next();
  };
}
