import { Response } from "express";

/** Format de succes commun : { success: true, message, data } */
export function sendSuccess<T>(res: Response, data: T, message = "OK", status = 200) {
  return res.status(status).json({ success: true, message, data });
}

export function sendCreated<T>(res: Response, data: T, message = "Cree") {
  return sendSuccess(res, data, message, 201);
}
