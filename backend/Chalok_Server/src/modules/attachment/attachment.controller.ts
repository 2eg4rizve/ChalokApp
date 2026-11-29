import path from "path";
import { NextFunction, Request, Response } from "express";
import { AttachmentKind, AttachmentStatus } from "../../../generated/prisma/enums";
import { BadRequestError, ValidationError } from "../../utils/errors";
import { sendCreated, sendOk } from "../../utils/sendResponse";
import attachmentServices from "./attachment.service";

const actor = (req: Request) => ({ id: req.user!.id, role: req.user!.role, garageId: req.user!.garageId });

const upload = async (req: Request, res: Response, next: NextFunction) => {
  try {
    if (!req.file) throw new BadRequestError("File is required.");
    const { entityType, entityId, kind = AttachmentKind.OTHER } = req.body;
    if (!entityType || !entityId) throw new BadRequestError("entityType and entityId are required.");
    if (!Object.values(AttachmentKind).includes(kind)) {
      throw new ValidationError(`Invalid kind. Allowed: ${Object.values(AttachmentKind).join(", ")}`);
    }
    const normalizedPath = req.file.path.replace(/\\/g, "/");
    const result = await attachmentServices.createAttachment({
      entityType: String(entityType).toUpperCase(),
      entityId: String(entityId),
      kind,
      fileKey: normalizedPath,
      fileUrl: `/${normalizedPath}`,
      fileName: path.basename(req.file.originalname),
      mimeType: req.file.mimetype,
      sizeBytes: req.file.size,
      isPublic: req.body.isPublic === true || req.body.isPublic === "true",
      uploadedById: req.user!.id,
    }, actor(req));
    return sendCreated(res, result, "Attachment uploaded successfully.");
  } catch (error) { next(error); }
};

const list = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const result = await attachmentServices.listEntityAttachments(
      String(req.params.entityType),
      String(req.params.entityId),
      actor(req),
    );
    return sendOk(res, result, "Attachments retrieved successfully.");
  } catch (error) { next(error); }
};

const updateStatus = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const { status } = req.body;
    if (!Object.values(AttachmentStatus).includes(status)) {
      throw new ValidationError(`Invalid status. Allowed: ${Object.values(AttachmentStatus).join(", ")}`);
    }
    const result = await attachmentServices.updateStatus(String(req.params.id), status);
    return sendOk(res, result, "Attachment status updated.");
  } catch (error) { next(error); }
};

const remove = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const result = await attachmentServices.deleteAttachment(String(req.params.id), actor(req));
    return sendOk(res, result, "Attachment deleted successfully.");
  } catch (error) { next(error); }
};

export default { upload, list, updateStatus, remove };

