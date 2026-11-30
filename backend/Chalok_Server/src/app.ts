import express, { Application } from "express";
import { toNodeHandler } from "better-auth/node";
import { auth } from "./lib/auth";
import cors from "cors";
import path from "path";
import errorHandler from "./middlewares/globalErrorHandler";
import { notFound } from "./middlewares/notFound";
import { userRouter } from "./modules/user/user.router";
import { dashboardReportRouter } from "./modules/dashboard/dashboard.router";
import { driverRouter } from "./modules/driver/driver.router";
import { menuPermissionRouter } from "./modules/menuPermission/menuPermission.router";
import { notificationRouter } from "./modules/notification/notification.router";
import { vehicleTypeRouter } from "./modules/vehicle/vehicle.router";
import { vehicleMovementRouter } from "./modules/vehicleInOut/vehicleInOut.router";
import { garageRouter } from "./modules/garage/garage.router";
import { attachmentRouter } from "./modules/attachment/attachment.router";
import { prisma } from "./lib/prisma";

const app: Application = express();

const allowedOrigins = [
  process.env.APP_URL,
  process.env.BETTER_AUTH_URL,
  process.env.MOBILE_APP_ORIGIN,
].filter(Boolean) as string[];

app.use(
  cors({
    origin: (origin, callback) => {
      // Native clients may omit Origin. Browser and explicit native origins
      // must match a configured trusted origin exactly.
      if (!origin || allowedOrigins.includes(origin)) {
        callback(null, true);
        return;
      }
      callback(new Error("Origin is not allowed by CORS."));
    },
    credentials: true,
  }),
);

app.use(express.json());

app.use("/uploads", express.static(path.resolve(process.cwd(), "uploads")));

app.get("/health", (_req, res) => {
  res.status(200).json({ success: true, status: "ok", uptime: process.uptime() });
});

app.get("/health/ready", async (_req, res) => {
  try {
    await prisma.$queryRaw`SELECT 1`;
    res.status(200).json({ success: true, status: "ready" });
  } catch {
    res.status(503).json({ success: false, status: "not_ready" });
  }
});

const authHandler = toNodeHandler(auth);
app.all("/api/auth/*splat", (req, res) => {
  // Flutter/desktop clients may omit Origin even though Better Auth requires
  // one for state-changing auth routes. Browser-supplied origins are never
  // overwritten and are still validated against trustedOrigins.
  if (!req.headers.origin) {
    req.headers.origin = process.env.APP_URL || "http://localhost:4000";
  }
  return authHandler(req, res);
});

app.use("/user/api/v1", userRouter);
app.use("/garage/api/v1", garageRouter);
app.use("/attachment/api/v1", attachmentRouter);
app.use("/driver/api/v1", driverRouter);
app.use("/vehicle/api/v1", vehicleTypeRouter);
app.use("/in-out/api/v1", vehicleMovementRouter);
app.use("/notification/api/v1", notificationRouter);
app.use("/dashboard/api/v1", dashboardReportRouter);
app.use("/menu-permission/api/v1", menuPermissionRouter);

app.get("/", (req, res) => {
  res.json({
    systemName: "Chalok App",
    message: "Chalok App Server is runing!",
    author: "MD.Kamrul Hasan",
    cont: "+8801823-855998",
  });
});
app.use(notFound);
app.use(errorHandler);

export default app;
