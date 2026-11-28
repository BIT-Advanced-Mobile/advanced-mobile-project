import { ErrorRequestHandler } from "express";
import { ZodError } from "zod";
import mongoose from "mongoose";
import { ApiError } from "../utils/ApiError";
import { env } from "../config/env";

/** Format d'erreur commun : { success: false, message, code, errors? } */
export const errorHandler: ErrorRequestHandler = (err, _req, res, _next) => {
  if (err instanceof ZodError) {
    res.status(400).json({
      success: false,
      message: "Donnees invalides",
      code: "VALIDATION_ERROR",
      errors: err.issues.map((i) => ({ field: i.path.join("."), message: i.message })),
    });
    return;
  }

  if (err instanceof ApiError) {
    res.status(err.statusCode).json({
      success: false,
      message: err.message,
      code: err.code,
      ...(err.details ? { errors: err.details } : {}),
    });
    return;
  }

  if (err instanceof mongoose.Error.CastError) {
    res.status(400).json({ success: false, message: "Identifiant invalide", code: "INVALID_ID" });
    return;
  }

  if (err?.code === 11000) {
    res.status(409).json({ success: false, message: "Valeur deja utilisee", code: "DUPLICATE_KEY" });
    return;
  }

  if (err?.type === "entity.parse.failed") {
    res.status(400).json({ success: false, message: "JSON invalide", code: "INVALID_JSON" });
    return;
  }

  console.error(err);
  res.status(500).json({
    success: false,
    message: env.NODE_ENV === "production" ? "Erreur interne du serveur" : String(err?.message ?? err),
    code: "INTERNAL_ERROR",
  });
};
