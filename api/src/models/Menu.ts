import { model, models, Schema, Types } from "mongoose";
import { jsonOptions } from "./modelOptions";

const menuSchema = new Schema(
  {
    date: { type: String, required: true, match: /^\d{4}-\d{2}-\d{2}$/ },
    title: { type: String, trim: true, default: "Menu du jour" },
    dishes: {
      type: [{ type: Schema.Types.ObjectId, ref: "Dish" }],
      default: [],
      validate: {
        validator: (ids: Types.ObjectId[]) => new Set(ids.map(String)).size === ids.length,
        message: "Un plat ne peut apparaitre qu'une fois dans le menu.",
      },
    },
    isActive: { type: Boolean, default: true, required: true },
    isPublished: { type: Boolean, default: false, required: true },
    isDeleted: { type: Boolean, default: false, required: true },
  },
  { timestamps: true, ...jsonOptions }
);

menuSchema.index({ date: 1 }, { unique: true, partialFilterExpression: { isDeleted: false } });
menuSchema.index({ isActive: 1, isDeleted: 1 });
export const Menu = models.Menu || model("Menu", menuSchema);
