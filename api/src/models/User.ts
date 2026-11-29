import { model, models, Schema } from "mongoose";
import { jsonOptions } from "./modelOptions";

export type UserRole = "student" | "staff" | "admin";

const userSchema = new Schema(
  {
    name: { type: String, required: true, trim: true, maxlength: 120 },
    email: { type: String, required: true, unique: true, lowercase: true, trim: true, maxlength: 254 },
    passwordHash: { type: String, required: true, select: false },
    role: { type: String, enum: ["student", "staff", "admin"], default: "student", required: true },
    phone: { type: String, trim: true, maxlength: 30 },
    isActive: { type: Boolean, default: true, required: true },
    fcmTokens: { type: [String], default: [] },
    refreshTokenHashes: { type: [String], default: [], select: false },
  },
  { timestamps: true, ...jsonOptions }
);

export const User = models.User || model("User", userSchema);
