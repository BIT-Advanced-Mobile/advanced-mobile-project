import mongoose, { Types } from "mongoose";
import { Router } from "express";
import { z } from "zod";
import { Dish, Order, TimeSlot } from "../models";
import { requireAuth, requireRole } from "../middlewares/auth";
import { validate } from "../middlewares/validate";
import { sendCreated, sendSuccess } from "../utils/apiResponse";
import { ApiError } from "../utils/ApiError";
import { env } from "../config/env";

const router = Router();
const id = z.string().regex(/^[a-f\d]{24}$/i, "Identifiant invalide");
const idParams = z.object({ id });
const pageQuery = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  status: z.enum(["received", "preparing", "ready", "collected", "cancelled"]).optional(),
});
const createSchema = z.object({
  body: z.object({
    timeSlotId: id,
    items: z.array(z.object({ dishId: id, quantity: z.number().int().min(1).max(100) })).min(1).max(50),
  }),
});

function slotStart(date: string, time: string): Date {
  return new Date(date + "T" + time + ":00.000Z");
}

router.post("/", requireAuth, requireRole("student"), validate(createSchema), async (_req, res) => {
  const auth = res.locals.auth as { userId: string };
  const body = (res.locals.validated as { body: z.infer<typeof createSchema>["body"] }).body;
  const dishIds = body.items.map((item) => item.dishId);
  if (new Set(dishIds).size !== dishIds.length) {
    throw ApiError.badRequest("Un plat ne peut apparaitre qu'une fois dans la commande", "DUPLICATE_ORDER_DISH");
  }

  const session = await mongoose.startSession();
  let createdOrder: InstanceType<typeof Order> | null = null;
  try {
    await session.withTransaction(async () => {
      const slot = await TimeSlot.findOne({
        _id: body.timeSlotId,
        isActive: true,
        isDeleted: false,
      }).session(session);
      if (!slot) throw ApiError.notFound("Creneau introuvable ou inactif", "TIME_SLOT_NOT_FOUND");

      if (slotStart(slot.date, slot.startTime).getTime() <= Date.now()) {
        throw ApiError.conflict("Ce creneau est deja passe", "TIME_SLOT_CLOSED");
      }

      const ids = dishIds.map((dishId) => new Types.ObjectId(dishId));
      const dishes = await Dish.find({
        _id: { $in: ids },
        isAvailable: true,
        isDeleted: false,
      }).session(session);
      if (dishes.length !== ids.length) {
        throw ApiError.conflict("Un ou plusieurs plats ne sont plus disponibles", "DISH_UNAVAILABLE");
      }

      const dishById = new Map(dishes.map((dish) => [dish.id, dish]));
      const items = body.items.map(({ dishId, quantity }) => {
        const dish = dishById.get(dishId);
        if (!dish) throw ApiError.conflict("Plat indisponible", "DISH_UNAVAILABLE");
        return { dishId: dish._id, name: dish.name, unitPrice: dish.price, quantity };
      });
      const totalAmount = items.reduce((sum, item) => sum + item.unitPrice * item.quantity, 0);
      if (!Number.isSafeInteger(totalAmount)) {
        throw ApiError.badRequest("Montant total invalide", "INVALID_ORDER_TOTAL");
      }

      const reserved = await TimeSlot.findOneAndUpdate(
        {
          _id: slot._id,
          isActive: true,
          isDeleted: false,
          $expr: { $lt: ["$bookedCount", "$capacity"] },
        },
        { $inc: { bookedCount: 1 } },
        { new: true, session }
      );
      if (!reserved) throw ApiError.conflict("Ce creneau est complet", "TIME_SLOT_FULL");

      const [order] = await Order.create([{
        studentId: new Types.ObjectId(auth.userId),
        timeSlotId: reserved._id,
        items,
        totalAmount,
        status: "received",
        statusHistory: [{ status: "received", changedAt: new Date(), changedBy: new Types.ObjectId(auth.userId) }],
      }], { session });
      createdOrder = order;
    });
  } finally {
    await session.endSession();
  }

  if (!createdOrder) throw new Error("La transaction de commande n'a retourne aucun resultat");
  return sendCreated(res, createdOrder, "Commande creee");
});

router.get("/", requireAuth, requireRole("student"), validate(z.object({ query: pageQuery })), async (_req, res) => {
  const auth = res.locals.auth as { userId: string };
  const { page, limit, status } = res.locals.validated.query as z.infer<typeof pageQuery>;
  const filter: Record<string, unknown> = { studentId: auth.userId };
  if (status) filter.status = status;

  const [items, total] = await Promise.all([
    Order.find(filter).sort({ createdAt: -1 }).skip((page - 1) * limit).limit(limit)
      .populate("timeSlotId"),
    Order.countDocuments(filter),
  ]);
  return sendSuccess(res, { items, page, limit, total }, "Commandes chargees");
});

router.get("/:id", requireAuth, requireRole("student"), validate(z.object({ params: idParams })), async (_req, res) => {
  const auth = res.locals.auth as { userId: string };
  const { id: orderId } = (res.locals.validated as { params: { id: string } }).params;
  const order = await Order.findOne({ _id: orderId, studentId: auth.userId }).populate("timeSlotId");
  if (!order) throw ApiError.notFound("Commande introuvable", "ORDER_NOT_FOUND");
  return sendSuccess(res, order, "Commande chargee");
});

router.patch("/:id/cancel", requireAuth, requireRole("student"), validate(z.object({ params: idParams })), async (_req, res) => {
  const auth = res.locals.auth as { userId: string };
  const { id: orderId } = (res.locals.validated as { params: { id: string } }).params;
  const session = await mongoose.startSession();
  let cancelledOrder: InstanceType<typeof Order> | null = null;

  try {
    await session.withTransaction(async () => {
      const order = await Order.findOne({ _id: orderId, studentId: auth.userId }).session(session);
      if (!order) throw ApiError.notFound("Commande introuvable", "ORDER_NOT_FOUND");
      if (order.status !== "received") {
        throw ApiError.conflict("Seules les commandes recues peuvent etre annulees", "ORDER_CANNOT_BE_CANCELLED");
      }

      const slot = await TimeSlot.findById(order.timeSlotId).session(session);
      if (!slot) throw ApiError.conflict("Le creneau de cette commande est introuvable", "TIME_SLOT_NOT_FOUND");

      const deadline = slotStart(slot.date, slot.startTime).getTime() - env.CANCEL_DEADLINE_MINUTES * 60_000;
      if (Date.now() >= deadline) {
        throw ApiError.conflict("La date limite d'annulation est depassee", "CANCELLATION_DEADLINE_PASSED");
      }

      const updated = await Order.findOneAndUpdate(
        { _id: order._id, studentId: auth.userId, status: "received" },
        {
          $set: { status: "cancelled" },
          $push: { statusHistory: { status: "cancelled", changedAt: new Date(), changedBy: new Types.ObjectId(auth.userId) } },
        },
        { new: true, session }
      );
      if (!updated) throw ApiError.conflict("La commande a deja ete modifiee", "ORDER_STATE_CONFLICT");

      const released = await TimeSlot.findOneAndUpdate(
        { _id: slot._id, bookedCount: { $gt: 0 } },
        { $inc: { bookedCount: -1 } },
        { new: true, session }
      );
      if (!released) throw ApiError.conflict("La reservation du creneau est incoherente", "CAPACITY_RELEASE_FAILED");

      cancelledOrder = updated;
    });
  } finally {
    await session.endSession();
  }

  if (!cancelledOrder) throw new Error("La transaction d'annulation n'a retourne aucun resultat");
  return sendSuccess(res, cancelledOrder, "Commande annulee");
});

export default router;
