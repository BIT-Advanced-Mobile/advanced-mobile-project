import { Router } from "express";
import { Types } from "mongoose";
import { z } from "zod";
import { Dish, Menu } from "../models";
import { isPrivileged, optionalAuth, requireAuth, requireRole } from "../middlewares/auth";
import { validate } from "../middlewares/validate";
import { sendCreated, sendSuccess } from "../utils/apiResponse";
import { ApiError } from "../utils/ApiError";

const router = Router();
const isDateOnly = (value: string) => {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const date = new Date(value + "T00:00:00.000Z");
  return !Number.isNaN(date.getTime()) && date.toISOString().slice(0, 10) === value;
};
const dateSchema = z.string().refine(isDateOnly, "Date attendue au format YYYY-MM-DD");
const querySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  date: dateSchema.optional(),
  includeUnpublished: z.enum(["true", "false"]).transform((value) => value === "true").default("false"),
});
const idParams = z.object({ id: z.string().regex(/^[a-f\d]{24}$/i, "Identifiant invalide") });
const dishIdsSchema = z.array(z.string().regex(/^[a-f\d]{24}$/i, "Identifiant de plat invalide")).max(100);
const createSchema = z.object({
  body: z.object({
    date: dateSchema,
    dishIds: dishIdsSchema,
    title: z.string().trim().min(1).max(120).optional(),
    isPublished: z.boolean().default(false),
  }),
});
const updateSchema = z.object({
  params: idParams,
  body: z.object({
    date: dateSchema.optional(),
    dishIds: dishIdsSchema.optional(),
    title: z.string().trim().min(1).max(120).optional(),
    isPublished: z.boolean().optional(),
    isActive: z.boolean().optional(),
  }).refine((body) => Object.keys(body).length > 0, "Au moins un champ doit etre fourni"),
});

async function validDishIds(ids: string[]): Promise<Types.ObjectId[]> {
  const unique = [...new Set(ids)];
  if (unique.length !== ids.length) {
    throw ApiError.badRequest("Un plat ne peut apparaitre qu'une fois", "DUPLICATE_MENU_DISH");
  }
  const found = await Dish.countDocuments({ _id: { $in: unique }, isDeleted: false });
  if (found !== unique.length) {
    throw ApiError.badRequest("Un ou plusieurs plats sont introuvables", "INVALID_MENU_DISH");
  }
  return unique.map((id) => new Types.ObjectId(id));
}

router.get("/", optionalAuth, validate(z.object({ query: querySchema })), async (_req, res) => {
  const { page, limit, date, includeUnpublished } = res.locals.validated.query as z.infer<typeof querySchema>;
  const canSeeUnpublished = includeUnpublished && isPrivileged(res);
  const filter: Record<string, unknown> = { isDeleted: false };
  if (!canSeeUnpublished) Object.assign(filter, { isActive: true, isPublished: true });
  if (date) filter.date = date;
  const [items, total] = await Promise.all([
    Menu.find(filter).populate({ path: "dishes", match: { isDeleted: false } })
      .sort({ date: 1 }).skip((page - 1) * limit).limit(limit),
    Menu.countDocuments(filter),
  ]);
  return sendSuccess(res, { items, page, limit, total }, "Menus charges");
});

router.get("/:id", optionalAuth, validate(z.object({ params: idParams, query: querySchema.pick({ includeUnpublished: true }) })), async (_req, res) => {
  const { id } = (res.locals.validated as { params: { id: string } }).params;
  const { includeUnpublished } = (res.locals.validated as { query: { includeUnpublished: boolean } }).query;
  const filter: Record<string, unknown> = { _id: id, isDeleted: false };
  if (!(includeUnpublished && isPrivileged(res))) Object.assign(filter, { isActive: true, isPublished: true });
  const menu = await Menu.findOne(filter)
    .populate({ path: "dishes", match: { isDeleted: false } });
  if (!menu) throw ApiError.notFound("Menu introuvable", "MENU_NOT_FOUND");
  return sendSuccess(res, menu, "Menu charge");
});

router.post("/", requireAuth, requireRole("staff", "admin"), validate(createSchema), async (_req, res) => {
  const body = (res.locals.validated as { body: z.infer<typeof createSchema>["body"] }).body;
  const menu = await Menu.create({
    date: body.date,
    dishes: await validDishIds(body.dishIds),
    title: body.title,
    isPublished: body.isPublished,
  });
  await menu.populate({ path: "dishes", match: { isDeleted: false } });
  return sendCreated(res, menu, "Menu cree");
});

router.patch("/:id", requireAuth, requireRole("staff", "admin"), validate(updateSchema), async (_req, res) => {
  const { id } = (res.locals.validated as { params: { id: string } }).params;
  const body = (res.locals.validated as { body: z.infer<typeof updateSchema>["body"] }).body;
  const update: Record<string, unknown> = {};
  if (body.date !== undefined) update.date = body.date;
  if (body.title !== undefined) update.title = body.title;
  if (body.isPublished !== undefined) update.isPublished = body.isPublished;
  if (body.isActive !== undefined) update.isActive = body.isActive;
  if (body.dishIds !== undefined) update.dishes = await validDishIds(body.dishIds);
  const menu = await Menu.findOneAndUpdate(
    { _id: id, isDeleted: false }, { $set: update }, { new: true, runValidators: true }
  ).populate({ path: "dishes", match: { isDeleted: false } });
  if (!menu) throw ApiError.notFound("Menu introuvable", "MENU_NOT_FOUND");
  return sendSuccess(res, menu, "Menu modifie");
});

router.delete("/:id", requireAuth, requireRole("staff", "admin"), validate(z.object({ params: idParams })), async (_req, res) => {
  const { id } = (res.locals.validated as { params: { id: string } }).params;
  const menu = await Menu.findOneAndUpdate(
    { _id: id, isDeleted: false },
    { $set: { isDeleted: true, isActive: false, isPublished: false } },
    { new: true }
  );
  if (!menu) throw ApiError.notFound("Menu introuvable", "MENU_NOT_FOUND");
  return sendSuccess(res, menu, "Menu desactive");
});

export default router;
