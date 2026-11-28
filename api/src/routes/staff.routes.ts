import { Router } from "express";
import { z } from "zod";
import { Order, TimeSlot } from "../models";
import { AuthContext, requireAuth, requireRole } from "../middlewares/auth";
import { validate } from "../middlewares/validate";
import { sendSuccess } from "../utils/apiResponse";
import { ApiError } from "../utils/ApiError";
import { sendOrderStatusNotification } from "../services/notifications";

const router = Router();
const statusSchema = z.enum(["received", "preparing", "ready", "collected", "cancelled"]);
const idParams = z.object({ id: z.string().regex(/^[a-f\d]{24}$/i, "Identifiant invalide") });
const isDateOnly = (value: string) => {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const date = new Date(value + "T00:00:00.000Z");
  return !Number.isNaN(date.getTime()) && date.toISOString().slice(0, 10) === value;
};
const querySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  status: statusSchema.optional(),
  date: z.string().refine(isDateOnly, "Date attendue au format YYYY-MM-DD").optional(),
});
const updateSchema = z.object({
  params: idParams,
  body: z.object({ status: z.enum(["preparing", "ready", "collected"]) }),
});

const transitions: Record<string, string[]> = {
  received: ["preparing"],
  preparing: ["ready"],
  ready: ["collected"],
  collected: [],
  cancelled: [],
};

router.get("/orders", requireAuth, requireRole("staff", "admin"), validate(z.object({ query: querySchema })), async (_req, res) => {
  const { page, limit, status, date } = res.locals.validated.query as z.infer<typeof querySchema>;
  const filter: Record<string, unknown> = {};
  if (status) filter.status = status;
  if (date) {
    const slots = await TimeSlot.find({ date }).select("_id");
    const slotIds = slots.map((slot) => slot._id);
    if (slotIds.length === 0) {
      return sendSuccess(res, { items: [], page, limit, total: 0 }, "Commandes chargees");
    }
    filter.timeSlotId = { $in: slotIds };
  }

  const [items, total] = await Promise.all([
    Order.find(filter).sort({ createdAt: -1 }).skip((page - 1) * limit).limit(limit)
      .populate("studentId", "name email phone")
      .populate("timeSlotId"),
    Order.countDocuments(filter),
  ]);
  return sendSuccess(res, { items, page, limit, total }, "Commandes chargees");
});

router.get("/orders/:id", requireAuth, requireRole("staff", "admin"), validate(z.object({ params: idParams })), async (_req, res) => {
  const { id } = (res.locals.validated as { params: { id: string } }).params;
  const order = await Order.findById(id)
    .populate("studentId", "name email phone")
    .populate("timeSlotId");
  if (!order) throw ApiError.notFound("Commande introuvable", "ORDER_NOT_FOUND");
  return sendSuccess(res, order, "Commande chargee");
});

router.patch("/orders/:id/status", requireAuth, requireRole("staff", "admin"), validate(updateSchema), async (_req, res) => {
  const { id } = (res.locals.validated as { params: { id: string } }).params;
  const { status: nextStatus } = (res.locals.validated as { body: z.infer<typeof updateSchema>["body"] }).body;
  const current = await Order.findById(id);
  if (!current) throw ApiError.notFound("Commande introuvable", "ORDER_NOT_FOUND");

  if (!transitions[current.status]?.includes(nextStatus)) {
    throw new ApiError(
      409,
      "Transition de statut interdite",
      "INVALID_ORDER_TRANSITION",
      [{ field: "status", message: current.status + " -> " + nextStatus + " n'est pas autorisee" }]
    );
  }

  const auth = res.locals.auth as AuthContext;
  const order = await Order.findOneAndUpdate(
    { _id: id, status: current.status },
    {
      $set: { status: nextStatus },
      $push: { statusHistory: { status: nextStatus, changedAt: new Date(), changedBy: auth.userId } },
    },
    { new: true, runValidators: true }
  ).populate("studentId", "name email phone").populate("timeSlotId");

  if (!order) {
    throw ApiError.conflict("La commande a ete modifiee par un autre membre du personnel", "ORDER_STATE_CONFLICT");
  }
  await sendOrderStatusNotification(current.studentId.toString(), order.id, nextStatus);
  return sendSuccess(res, order, "Statut de commande mis a jour");
});

export default router;
