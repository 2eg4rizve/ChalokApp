import express, { Router } from "express";
import auth, { UserRole } from "../../middlewares/auth";
import createUploadFile from "../../middlewares/createUploadFile";
import attachmentController from "./attachment.controller";
import idempotency from "../../middlewares/idempotency";

const router = express.Router();
const uploader = createUploadFile("./uploads/attachments");

router.post("/upload", auth(), idempotency(), uploader.single("file"), attachmentController.upload);
router.get("/entity/:entityType/:entityId", auth(), attachmentController.list);
router.patch("/:id/status", auth(UserRole.ADMIN, UserRole.SUPER_ADMIN), idempotency(), attachmentController.updateStatus);
router.delete("/:id", auth(), idempotency(), attachmentController.remove);

export const attachmentRouter: Router = router;
