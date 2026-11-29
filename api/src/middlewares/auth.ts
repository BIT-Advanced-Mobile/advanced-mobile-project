import { RequestHandler } from "express";
import jwt, { JwtPayload } from "jsonwebtoken";
import { env } from "../config/env";
import { User, UserRole } from "../models";
import { ApiError } from "../utils/ApiError";
import type { Response } from "express";

export type AuthContext = { userId: string; role: UserRole };

const roles: UserRole[] = ["student", "staff", "admin"];

async function authenticate(req: Parameters<RequestHandler>[0], res: Parameters<RequestHandler>[1], next: Parameters<RequestHandler>[2], optional: boolean) {
  const authorization = req.header("authorization");
  if (!authorization && optional) return next();
  const [scheme, token] = authorization?.split(" ") ?? [];

  if (scheme?.toLowerCase() !== "bearer" || !token) {
    return next(ApiError.unauthorized("Jeton d'acces requis", "ACCESS_TOKEN_REQUIRED"));
  }

  let payload: string | JwtPayload;
  try {
    payload = jwt.verify(token, env.JWT_ACCESS_SECRET);
  } catch (error) {
    const code = error instanceof jwt.TokenExpiredError ? "ACCESS_TOKEN_EXPIRED" : "INVALID_ACCESS_TOKEN";
    return next(ApiError.unauthorized("Jeton d'acces invalide ou expire", code));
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
}

export const requireAuth: RequestHandler = (req, res, next) => authenticate(req, res, next, false);
export const optionalAuth: RequestHandler = (req, res, next) => authenticate(req, res, next, true);

export function isPrivileged(res: Response): boolean {
  const auth = res.locals.auth as AuthContext | undefined;
  return auth?.role === "staff" || auth?.role === "admin";
}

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
