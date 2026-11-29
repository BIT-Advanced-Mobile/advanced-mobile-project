import { model, models, Schema, Types } from "mongoose";
import { jsonOptions } from "./modelOptions";

const orderItemSchema = new Schema(
  {
    dishId: { type: Schema.Types.ObjectId, ref: "Dish", required: true },
    name: { type: String, required: true, trim: true },
    unitPrice: { type: Number, required: true, min: 0, validate: Number.isSafeInteger },
    quantity: { type: Number, required: true, min: 1, validate: Number.isSafeInteger },
  },
  { _id: false }
);

const statusHistorySchema = new Schema(
  {
    status: {
      type: String,
      enum: ["received", "preparing", "ready", "collected", "cancelled"],
      required: true,
    },
    changedAt: { type: Date, required: true, default: Date.now },
    changedBy: { type: Schema.Types.ObjectId, ref: "User", required: true },
  },
  { _id: false }
);

const orderSchema = new Schema(
  {
    studentId: { type: String, required: true, index: true },
    timeSlotId: { type: String, required: true },
    items: { type: [orderItemSchema], required: true, validate: (items: unknown[]) => items.length > 0 },
    totalAmount: { type: Number, required: true, min: 0, validate: Number.isSafeInteger },
    status: {
      type: String,
      enum: ["received", "preparing", "ready", "collected", "cancelled"],
      default: "received",
      required: true,
      index: true,
    },
    statusHistory: { type: [statusHistorySchema], default: [] },
    cancelledAt: { type: Date, default: null },
  },
  { timestamps: true, ...jsonOptions }
);

orderSchema.index({ studentId: 1, createdAt: -1 });
orderSchema.index({ timeSlotId: 1, status: 1 });
orderSchema.virtual("timeSlot", {
  ref: "TimeSlot",
  localField: "timeSlotId",
  foreignField: "_id",
  justOne: true,
});
orderSchema.virtual("student", {
  ref: "User",
  localField: "studentId",
  foreignField: "_id",
  justOne: true,
});
export const Order = models.Order || model("Order", orderSchema);
