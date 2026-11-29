import { NextFunction, Request, Response } from "express";
import { prisma } from "../lib/prisma";
import { ConflictError, ValidationError } from "../utils/errors";

const idempotency = (ttlHours = 24) =>
  async (req: Request, res: Response, next: NextFunction) => {
    const rawKey = req.header("idempotency-key") || req.header("x-idempotency-key");
    if (!rawKey) return next();
    if (!req.user?.id) return next(new ValidationError("Authenticated user is required for idempotency."));

    const key = rawKey.trim();
    if (key.length < 8 || key.length > 128) {
      return next(new ValidationError("Idempotency-Key must contain 8 to 128 characters."));
    }

    try {
      if (Math.random() < 0.01) {
        void prisma.idempotencyRecord.deleteMany({
          where: { expiresAt: { lt: new Date() } },
        }).catch(() => undefined);
      }
      const operationPath = `${req.baseUrl}${req.path}`;
      let existing = await prisma.idempotencyRecord.findUnique({
        where: { key_userId: { key, userId: req.user.id } },
      });

      if (existing && existing.expiresAt <= new Date()) {
        await prisma.idempotencyRecord.delete({ where: { id: existing.id } });
        existing = null;
      }

      if (existing) {
        if (existing.method !== req.method || existing.path !== operationPath) {
          throw new ConflictError("This Idempotency-Key was used for another operation.");
        }
        if (existing.state === "COMPLETED" && existing.response !== null) {
          return res.status(existing.statusCode || 200).json(existing.response);
        }
        throw new ConflictError("An operation with this Idempotency-Key is still processing.");
      }

      const expiresAt = new Date(Date.now() + ttlHours * 60 * 60 * 1000);
      try {
        await prisma.idempotencyRecord.create({
          data: { key, userId: req.user.id, method: req.method, path: operationPath, expiresAt },
        });
      } catch {
        throw new ConflictError("An operation with this Idempotency-Key is already processing.");
      }

      const originalJson = res.json.bind(res);
      res.json = ((body: unknown) => {
        const serializableBody = JSON.parse(JSON.stringify(body ?? null));
        void prisma.idempotencyRecord.update({
          where: { key_userId: { key, userId: req.user!.id } },
          data: {
            state: "COMPLETED",
            statusCode: res.statusCode,
            response: serializableBody,
          },
        }).catch((error) => console.error("Failed to persist idempotent response:", error));
        return originalJson(body);
      }) as Response["json"];

      next();
    } catch (error) {
      next(error);
    }
  };

export default idempotency;

