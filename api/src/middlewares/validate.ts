import { RequestHandler } from "express";
import { ZodTypeAny } from "zod";

/**
 * Valide { body, query, params } avec Zod.
 * Express 5 : req.query est en lecture seule, donc le resultat valide
 * est stocke dans res.locals.validated (body est aussi remplace).
 */
export const validate =
  (schema: ZodTypeAny): RequestHandler =>
  (req, res, next) => {
    const result = schema.parse({ body: req.body, query: req.query, params: req.params });
    res.locals.validated = result;
    if (result.body !== undefined) req.body = result.body;
    next();
  };
