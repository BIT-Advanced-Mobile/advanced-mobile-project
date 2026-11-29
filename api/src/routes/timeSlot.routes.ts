import { Router } from "express";
import { z } from "zod";
import { TimeSlot } from "../models";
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
const timeSchema = z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/, "Heure attendue au format HH:mm");
const idParams = z.object({ id: z.string().regex(/^[a-f\d]{24}$/i, "Identifiant invalide") });
const pageQuery = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  date: dateSchema.optional(),
  availableOnly: z.enum(["true", "false"]).transform((v) => v === "true").default("false"),
  includeInactive: z.enum(["true", "false"]).transform((v) => v === "true").default("false"),
});
const slotFields = {
  date: dateSchema,
  startTime: timeSchema,
  endTime: timeSchema,
  capacity: z.number().int().min(1).max(10000).safe(),
};
const createSchema = z.object({ body: z.object(slotFields) });
const updateSchema = z.object({
  params: idParams,
  body: z.object({
    date: slotFields.date.optional(),
    startTime: slotFields.startTime.optional(),
    endTime: slotFields.endTime.optional(),
    capacity: slotFields.capacity.optional(),
    isActive: z.boolean().optional(),
  }).refine((body) => Object.keys(body).length > 0, "Au moins un champ doit etre fourni"),
});

function assertValidRange(startTime: string, endTime: string) {
  if (startTime >= endTime) {
    throw ApiError.badRequest("L'heure de fin doit etre apres l'heure de debut", "INVALID_TIME_RANGE");
  }
}

async function assertNoOverlap(
  date: string,
  startTime: string,
  endTime: string,
  excludeId?: string
) {
  const filter: Record<string, unknown> = {
    date,
    isDeleted: false,
    startTime: { $lt: endTime },
    endTime: { $gt: startTime },
  };
  if (excludeId) filter._id = { $ne: excludeId };
  const conflict = await TimeSlot.exists(filter);
  if (conflict) throw ApiError.conflict("Ce creneau chevauche un autre creneau", "TIME_SLOT_OVERLAP");
}

router.get("/", optionalAuth, validate(z.object({ query: pageQuery })), async (_req, res) => {
  const { page, limit, date, availableOnly, includeInactive } = res.locals.validated.query as z.infer<typeof pageQuery>;
  const filter: Record<string, unknown> = { isDeleted: false };
  if (!(includeInactive && isPrivileged(res))) filter.isActive = true;
  if (date) filter.date = date;
  if (availableOnly) filter.$expr = { $lt: ["$bookedCount", "$capacity"] };

  const [items, total] = await Promise.all([
    TimeSlot.find(filter).sort({ date: 1, startTime: 1 }).skip((page - 1) * limit).limit(limit),
    TimeSlot.countDocuments(filter),
  ]);
  return sendSuccess(res, { items, page, limit, total }, "Creneaux charges");
});

router.get("/:id", optionalAuth, validate(z.object({ params: idParams, query: pageQuery.pick({ includeInactive: true }) })), async (_req, res) => {
  const { id } = (res.locals.validated as { params: { id: string } }).params;
  const { includeInactive } = (res.locals.validated as { query: { includeInactive: boolean } }).query;
  const filter: Record<string, unknown> = { _id: id, isDeleted: false };
  if (!(includeInactive && isPrivileged(res))) filter.isActive = true;
  const slot = await TimeSlot.findOne(filter);
  if (!slot) throw ApiError.notFound("Creneau introuvable", "TIME_SLOT_NOT_FOUND");
  return sendSuccess(res, slot, "Creneau charge");
});

router.post("/", requireAuth, requireRole("staff", "admin"), validate(createSchema), async (_req, res) => {
  const body = (res.locals.validated as { body: z.infer<typeof createSchema>["body"] }).body;
  assertValidRange(body.startTime, body.endTime);
  await assertNoOverlap(body.date, body.startTime, body.endTime);
  const slot = await TimeSlot.create(body);
  return sendCreated(res, slot, "Creneau cree");
});

router.patch("/:id", requireAuth, requireRole("staff", "admin"), validate(updateSchema), async (_req, res) => {
  const { id } = (res.locals.validated as { params: { id: string } }).params;
  const body = (res.locals.validated as { body: z.infer<typeof updateSchema>["body"] }).body;
  const current = await TimeSlot.findOne({ _id: id, isDeleted: false });
  if (!current) throw ApiError.notFound("Creneau introuvable", "TIME_SLOT_NOT_FOUND");

  const date = body.date ?? current.date;
  const startTime = body.startTime ?? current.startTime;
  const endTime = body.endTime ?? current.endTime;
  assertValidRange(startTime, endTime);
  await assertNoOverlap(date, startTime, endTime, id);

  const update: Record<string, unknown> = { ...body };
  if (body.capacity !== undefined && body.capacity < current.bookedCount) {
    throw ApiError.conflict("La capacite ne peut pas etre inferieure aux reservations", "CAPACITY_BELOW_BOOKED");
  }

  const slot = await TimeSlot.findOneAndUpdate(
    { _id: id, isDeleted: false, bookedCount: { $lte: body.capacity ?? current.capacity } },
    { $set: update },
    { new: true, runValidators: true }
  );
  if (!slot) throw ApiError.conflict("Le creneau a change pendant la modification", "TIME_SLOT_UPDATE_CONFLICT");
  return sendSuccess(res, slot, "Creneau modifie");
});

router.delete("/:id", requireAuth, requireRole("staff", "admin"), validate(z.object({ params: idParams })), async (_req, res) => {
  const { id } = (res.locals.validated as { params: { id: string } }).params;
  const slot = await TimeSlot.findOneAndUpdate(
    { _id: id, isDeleted: false },
    { $set: { isDeleted: true, isActive: false } },
    { new: true }
  );
  if (!slot) throw ApiError.notFound("Creneau introuvable", "TIME_SLOT_NOT_FOUND");
  return sendSuccess(res, slot, "Creneau desactive");
});

export default router;
