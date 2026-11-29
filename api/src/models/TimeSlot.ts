import { model, models, Schema } from "mongoose";
import { jsonOptions } from "./modelOptions";

const timeSlotSchema = new Schema(
  {
    date: { type: String, required: true, match: /^\d{4}-\d{2}-\d{2}$/ },
    startTime: { type: String, required: true, match: /^([01]\d|2[0-3]):[0-5]\d$/ },
    endTime: { type: String, required: true, match: /^([01]\d|2[0-3]):[0-5]\d$/ },
    capacity: { type: Number, required: true, min: 1, validate: Number.isSafeInteger },
    bookedCount: { type: Number, default: 0, min: 0, validate: Number.isSafeInteger },
    isActive: { type: Boolean, default: true, required: true },
    isDeleted: { type: Boolean, default: false, required: true },
  },
  { timestamps: true, ...jsonOptions }
);

timeSlotSchema.index(
  { date: 1, startTime: 1, endTime: 1 },
  { unique: true, partialFilterExpression: { isDeleted: false } },
);
timeSlotSchema.index({ date: 1, isActive: 1, isDeleted: 1 });
timeSlotSchema.virtual("remaining").get(function (this: { capacity: number; bookedCount: number }) {
  return Math.max(0, this.capacity - this.bookedCount);
});
timeSlotSchema.virtual("isFull").get(function (this: { capacity: number; bookedCount: number }) {
  return this.bookedCount >= this.capacity;
});
export const TimeSlot = models.TimeSlot || model("TimeSlot", timeSlotSchema);
