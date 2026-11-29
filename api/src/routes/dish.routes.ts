import { Router } from "express";
import { z } from "zod";
import { Dish } from "../models";
import { isPrivileged, optionalAuth, requireAuth, requireRole } from "../middlewares/auth";
import { validate } from "../middlewares/validate";
import { sendCreated, sendSuccess } from "../utils/apiResponse";
import { ApiError } from "../utils/ApiError";

const router = Router();
const querySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  category: z.string().trim().min(1).max(60).optional(),
  search: z.string().trim().min(1).max(120).optional(),
  includeUnavailable: z.enum(["true", "false"]).transform((value) => value === "true").default("false"),
});
const idParams = z.object({ id: z.string().regex(/^[a-f\d]{24}$/i, "Identifiant invalide") });
const fields = {
  name: z.string().trim().min(2).max(120),
  description: z.string().trim().max(1000).optional(),
  price: z.number().int().nonnegative().safe(),
  category: z.string().trim().min(1).max(60).optional(),
  imageUrl: z.string().trim().url().or(z.literal("")).optional(),
  isAvailable: z.boolean().optional(),
};
const createSchema = z.object({ body: z.object(fields) });
const updateSchema = z.object({
  params: idParams,
  body: z.object({
    name: fields.name.optional(),
    description: fields.description,
    price: fields.price.optional(),
    category: fields.category.optional(),
    imageUrl: fields.imageUrl,
    isAvailable: fields.isAvailable,
  }).refine((body) => Object.keys(body).length > 0, "Au moins un champ doit etre fourni"),
});

router.get("/", optionalAuth, validate(z.object({ query: querySchema })), async (_req, res) => {
  const { page, limit, category, search, includeUnavailable } = res.locals.validated.query as z.infer<typeof querySchema>;
  const filter: Record<string, unknown> = { isDeleted: false };
  if (!(includeUnavailable && isPrivileged(res))) filter.isAvailable = true;
  if (category) filter.category = category;
  if (search) {
    const escaped = search.split("").map((c) => ".*+?^$()|[]{}\\".includes(c) ? "\\" + c : c).join("");
    filter.name = { $regex: escaped, $options: "i" };
  }
  const [items, total] = await Promise.all([
    Dish.find(filter).sort({ category: 1, name: 1 }).skip((page - 1) * limit).limit(limit),
    Dish.countDocuments(filter),
  ]);
  return sendSuccess(res, { items, page, limit, total }, "Plats charges");
});

router.get("/:id", optionalAuth, validate(z.object({ params: idParams, query: querySchema.pick({ includeUnavailable: true }) })), async (_req, res) => {
  const { id } = (res.locals.validated as { params: { id: string } }).params;
  const { includeUnavailable } = (res.locals.validated as { query: { includeUnavailable: boolean } }).query;
  const filter: Record<string, unknown> = { _id: id, isDeleted: false };
  if (!(includeUnavailable && isPrivileged(res))) filter.isAvailable = true;
  const dish = await Dish.findOne(filter);
  if (!dish) throw ApiError.notFound("Plat introuvable", "DISH_NOT_FOUND");
  return sendSuccess(res, dish, "Plat charge");
});

router.post("/", requireAuth, requireRole("staff", "admin"), validate(createSchema), async (req, res) => {
  const dish = await Dish.create(req.body);
  return sendCreated(res, dish, "Plat cree");
});

router.patch("/:id", requireAuth, requireRole("staff", "admin"), validate(updateSchema), async (_req, res) => {
  const { id } = (res.locals.validated as { params: { id: string } }).params;
  const body = (res.locals.validated as { body: Record<string, unknown> }).body;
  const dish = await Dish.findOneAndUpdate(
    { _id: id, isDeleted: false }, { $set: body }, { new: true, runValidators: true }
  );
  if (!dish) throw ApiError.notFound("Plat introuvable", "DISH_NOT_FOUND");
  return sendSuccess(res, dish, "Plat modifie");
});

router.delete("/:id", requireAuth, requireRole("staff", "admin"), validate(z.object({ params: idParams })), async (_req, res) => {
  const { id } = (res.locals.validated as { params: { id: string } }).params;
  const dish = await Dish.findOneAndUpdate(
    { _id: id, isDeleted: false },
    { $set: { isDeleted: true, isAvailable: false } },
    { new: true }
  );
  if (!dish) throw ApiError.notFound("Plat introuvable", "DISH_NOT_FOUND");
  return sendSuccess(res, dish, "Plat desactive");
});

export default router;
