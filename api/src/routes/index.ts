import { RequestHandler, Router } from "express";
import swaggerUi from "swagger-ui-express";
import { openApiSpec } from "../docs/openapi";
import adminRoutes from "./admin.routes";
import authRoutes from "./auth.routes";
import dishRoutes from "./dish.routes";
import menuRoutes from "./menu.routes";
import orderRoutes from "./order.routes";
import staffRoutes from "./staff.routes";
import timeSlotRoutes from "./timeSlot.routes";
import userRoutes from "./user.routes";

const router = Router();

const swaggerCsp: RequestHandler = (_req, res, next) => {
  res.setHeader(
    "Content-Security-Policy",
    "default-src 'self'; base-uri 'self'; object-src 'none'; img-src 'self' data:; connect-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'"
  );
  next();
};

router.get("/health", (_req, res) => {
  res.json({ success: true, message: "OK", data: { status: "up", time: new Date().toISOString() } });
});

router.get("/docs.json", (_req, res) => res.json(openApiSpec));
router.use("/docs", swaggerCsp, swaggerUi.serve, swaggerUi.setup(openApiSpec as object));

router.use("/auth", authRoutes);
router.use("/users", userRoutes);
router.use("/dishes", dishRoutes);
router.use("/menus", menuRoutes);
router.use("/time-slots", timeSlotRoutes);
router.use("/orders", orderRoutes);
router.use("/staff", staffRoutes);
router.use("/admin", adminRoutes);

export default router;
