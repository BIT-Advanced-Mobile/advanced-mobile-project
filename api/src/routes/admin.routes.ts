import { Router } from "express";
import { z } from "zod";
import { User, UserRole } from "../models";
import { AuthContext, requireAuth, requireRole } from "../middlewares/auth";
import { validate } from "../middlewares/validate";
import { sendSuccess } from "../utils/apiResponse";
import { ApiError } from "../utils/ApiError";

const router = Router();
const idParams = z.object({ id: z.string().regex(/^[a-f\d]{24}$/i, "Identifiant invalide") });
const querySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  role: z.enum(["student", "staff", "admin"]).optional(),
  isActive: z.enum(["true", "false"]).transform((value) => value === "true").optional(),
  search: z.string().trim().min(1).max(120).optional(),
});
const roleSchema = z.object({
  params: idParams,
  body: z.object({ role: z.enum(["student", "staff", "admin"]) }),
});
const statusSchema = z.object({
  params: idParams,
  body: z.object({ isActive: z.boolean() }),
});

function escapeRegex(value: string) {
  const meta = ".*+?^" + "$" + "()|[]{}" + "\\";
  return value.split("").map((char) => meta.includes(char) ? "\\" + char : char).join("");
}

function serializeUser(user: {
  id: string; name: string; email: string; role: UserRole; isActive: boolean;
  phone?: string; createdAt?: Date;
}) {
  return {
    id: user.id,
    name: user.name,
    email: user.email,
    role: user.role,
    isActive: user.isActive,
    ...(user.phone ? { phone: user.phone } : {}),
    ...(user.createdAt ? { createdAt: user.createdAt } : {}),
  };
}

router.get("/users", requireAuth, requireRole("admin"), validate(z.object({ query: querySchema })), async (_req, res) => {
  const { page, limit, role, isActive, search } = res.locals.validated.query as z.infer<typeof querySchema>;
  const filter: Record<string, unknown> = {};
  if (role) filter.role = role;
  if (isActive !== undefined) filter.isActive = isActive;
  if (search) {
    const pattern = new RegExp(escapeRegex(search), "i");
    filter.$or = [{ name: pattern }, { email: pattern }];
  }

  const [users, total] = await Promise.all([
    User.find(filter).select("name email role isActive phone createdAt")
      .sort({ createdAt: -1 }).skip((page - 1) * limit).limit(limit),
    User.countDocuments(filter),
  ]);
  return sendSuccess(res, { items: users.map(serializeUser), page, limit, total }, "Utilisateurs charges");
});

router.patch("/users/:id/role", requireAuth, requireRole("admin"), validate(roleSchema), async (_req, res) => {
  const auth = res.locals.auth as AuthContext;
  const { id } = (res.locals.validated as { params: { id: string } }).params;
  const { role } = (res.locals.validated as { body: { role: UserRole } }).body;
  if (id === auth.userId) {
    throw ApiError.conflict("Un administrateur ne peut pas modifier son propre role", "SELF_ROLE_CHANGE_FORBIDDEN");
  }

  const current = await User.findById(id).select("role isActive");
  if (!current) throw ApiError.notFound("Utilisateur introuvable", "USER_NOT_FOUND");
  if (current.role === "admin" && current.isActive && role !== "admin") {
    const others = await User.countDocuments({ _id: { $ne: current._id }, role: "admin", isActive: true });
    if (others === 0) throw ApiError.conflict("Le dernier administrateur actif ne peut pas etre retrograde", "LAST_ACTIVE_ADMIN");
  }

  const user = await User.findByIdAndUpdate(id, { $set: { role } }, { new: true })
    .select("name email role isActive phone createdAt");
  if (!user) throw ApiError.notFound("Utilisateur introuvable", "USER_NOT_FOUND");
  return sendSuccess(res, serializeUser(user), "Role utilisateur mis a jour");
});

router.patch("/users/:id/status", requireAuth, requireRole("admin"), validate(statusSchema), async (_req, res) => {
  const auth = res.locals.auth as AuthContext;
  const { id } = (res.locals.validated as { params: { id: string } }).params;
  const { isActive } = (res.locals.validated as { body: { isActive: boolean } }).body;
  if (id === auth.userId && !isActive) {
    throw ApiError.conflict("Un administrateur ne peut pas desactiver son propre compte", "SELF_DEACTIVATION_FORBIDDEN");
  }

  const current = await User.findById(id).select("role isActive");
  if (!current) throw ApiError.notFound("Utilisateur introuvable", "USER_NOT_FOUND");
  if (!isActive && current.role === "admin" && current.isActive) {
    const others = await User.countDocuments({ _id: { $ne: current._id }, role: "admin", isActive: true });
    if (others === 0) throw ApiError.conflict("Le dernier administrateur actif ne peut pas etre desactive", "LAST_ACTIVE_ADMIN");
  }

  const update = isActive
    ? { $set: { isActive: true } }
    : { $set: { isActive: false }, $unset: { refreshTokenHash: 1 } };
  const user = await User.findByIdAndUpdate(id, update, { new: true })
    .select("name email role isActive phone createdAt");
  if (!user) throw ApiError.notFound("Utilisateur introuvable", "USER_NOT_FOUND");
  return sendSuccess(res, serializeUser(user), isActive ? "Compte active" : "Compte desactive");
});

export default router;
