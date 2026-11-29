import express from "express";
import helmet from "helmet";
import cors from "cors";
import morgan from "morgan";
import { env } from "./config/env";
import routes from "./routes";
import { notFound } from "./middlewares/notFound";
import { errorHandler } from "./middlewares/errorHandler";
import { globalLimiter } from "./middlewares/rateLimit";

export function createApp() {
  const app = express();
  app.set("trust proxy", 1);

  app.use(helmet());
  app.use(
    cors({
      origin: env.CORS_ORIGINS === "*" ? true : env.CORS_ORIGINS.split(",").map((s) => s.trim()),
    })
  );
  app.use(express.json({ limit: "1mb" }));
  if (env.NODE_ENV !== "test") app.use(morgan("dev"));

  app.use((req, _res, next) => {
    if (req.method === "PUT" && /^\/api\/(dishes|menus|time-slots)\/[a-f\d]{24}\/?$/i.test(req.path)) {
      req.method = "PATCH";
    }
    next();
  });
  app.use("/api", globalLimiter, routes);

  app.use(notFound);
  app.use(errorHandler);
  return app;
}
