import { model, models, Schema } from "mongoose";
import { jsonOptions } from "./modelOptions";

const dishSchema = new Schema(
  {
    name: { type: String, required: true, trim: true, maxlength: 120 },
    description: { type: String, trim: true, maxlength: 1000, default: "" },
    price: { type: Number, required: true, min: 0, validate: Number.isSafeInteger },
    category: { type: String, required: true, trim: true, maxlength: 60 },
    imageUrl: { type: String, trim: true, default: "" },
    isAvailable: { type: Boolean, default: true, required: true },
    isDeleted: { type: Boolean, default: false, required: true },
  },
  { timestamps: true, ...jsonOptions }
);

dishSchema.index({ isAvailable: 1, isDeleted: 1, category: 1 });
export const Dish = models.Dish || model("Dish", dishSchema);
