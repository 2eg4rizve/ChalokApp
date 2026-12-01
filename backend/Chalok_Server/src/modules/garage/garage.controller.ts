import { NextFunction, Request, Response } from "express";
import { BadRequestError, ValidationError } from "../../utils/errors";
import { sendCreated, sendOk } from "../../utils/sendResponse";
import garageServices from "./garage.service";
import attachmentServices from "../attachment/attachment.service";
import { AttachmentKind } from "../../../generated/prisma/enums";

const actor = (req: Request) => ({
  id: req.user!.id,
  role: req.user!.role,
  garageId: req.user!.garageId,
});

const numberOrUndefined = (value: unknown, field: string) => {
  if (value === undefined || value === null || value === "") return undefined;
  const parsed = Number(value);
  if (!Number.isFinite(parsed)) throw new ValidationError(`${field} must be a number.`);
  return parsed;
};

const createGarage = async (req: Request, res: Response, next: NextFunction) => {
  try {
    if (req.body.logoUrl) {
      throw new BadRequestError("External logo URLs are not accepted. Upload a file instead.");
    }
    const logoUrl = req.file?.path;
    const { nameBn, nameEn, location } = req.body;
    if (!nameBn || !nameEn || !location) {
      throw new BadRequestError("nameBn, nameEn and location are required.");
    }
    const latitude = numberOrUndefined(req.body.latitude, "latitude");
    const longitude = numberOrUndefined(req.body.longitude, "longitude");
    const garageBody = { ...req.body };
    delete garageBody.latitude;
    delete garageBody.longitude;
    delete garageBody.isActive;
    delete garageBody.isVerified;
    delete garageBody.updatedById;
    delete garageBody.logoUrl;
    const result = await garageServices.createGarage({
      ...garageBody,
      nameBn: String(nameBn).trim(),
      nameEn: String(nameEn).trim(),
      location: String(location).trim(),
      logoUrl: logoUrl || "",
      ...(latitude !== undefined && { latitude }),
      ...(longitude !== undefined && { longitude }),
      enterById: req.user!.id,
    });
    if (req.file) {
      await attachmentServices.createFileAttachment(
        {
          entityType: "GARAGE",
          entityId: result.id,
          kind: AttachmentKind.PHOTO,
          file: req.file,
          uploadedById: req.user!.id,
          isPublic: true,
        },
        actor(req),
      );
    }
    return sendCreated(res, result, "Garage request submitted successfully.");
  } catch (error) { next(error); }
};

const getAllGarages = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const { search, isActive, isVerified } = req.query;
    const result = await garageServices.getAllGarages({
      ...(typeof search === "string" && { search }),
      ...(isActive !== undefined && { isActive: isActive === "true" }),
      ...(isVerified !== undefined && { isVerified: isVerified === "true" }),
    });
    return sendOk(res, result, "Garages retrieved successfully.");
  } catch (error) { next(error); }
};

const getMyGarages = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const result = await garageServices.getMyGarages(req.user!.id, req.user!.garageId);
    return sendOk(res, result, "Your garages retrieved successfully.");
  } catch (error) { next(error); }
};

const getGarage = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const id = String(req.params.id || "");
    const result = await garageServices.assertGarageAccess(id, actor(req));
    return sendOk(res, result, "Garage retrieved successfully.");
  } catch (error) { next(error); }
};

const updateGarage = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const id = String(req.params.id || "");
    if (req.body.logoUrl) {
      throw new BadRequestError("External logo URLs are not accepted. Upload a file instead.");
    }
    const logoUrl = req.file?.path;
    const garageBody = { ...req.body };
    delete garageBody.logoUrl;
    delete garageBody.latitude;
    delete garageBody.longitude;
    const payload = {
      ...garageBody,
      ...(logoUrl && { logoUrl }),
      ...(req.body.latitude !== undefined && { latitude: numberOrUndefined(req.body.latitude, "latitude") }),
      ...(req.body.longitude !== undefined && { longitude: numberOrUndefined(req.body.longitude, "longitude") }),
      updatedById: req.user!.id,
    };
    delete payload.enterById;
    delete payload.isVerified;
    delete payload.isActive;
    const result = await garageServices.updateGarage(id, payload, actor(req));
    if (req.file) {
      await attachmentServices.createFileAttachment(
        {
          entityType: "GARAGE",
          entityId: result.id,
          kind: AttachmentKind.PHOTO,
          file: req.file,
          uploadedById: req.user!.id,
          isPublic: true,
        },
        actor(req),
      );
    }
    return sendOk(res, result, "Garage updated successfully.");
  } catch (error) { next(error); }
};

const deleteGarage = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const result = await garageServices.deleteGarage(String(req.params.id || ""), actor(req));
    return sendOk(res, result, "Garage deleted successfully.");
  } catch (error) { next(error); }
};

const reviewGarage = async (req: Request, res: Response, next: NextFunction) => {
  try {
    if (typeof req.body.approved !== "boolean") {
      throw new BadRequestError("approved must be a boolean.");
    }
    const result = await garageServices.reviewGarage(
      String(req.params.id || ""),
      req.body.approved,
      req.user!.id,
      req.body.approvalRemarks,
    );
    return sendOk(res, result, req.body.approved ? "Garage approved." : "Garage rejected.");
  } catch (error) { next(error); }
};

const setGarageStatus = async (req: Request, res: Response, next: NextFunction) => {
  try {
    if (typeof req.body.isActive !== "boolean") {
      throw new BadRequestError("isActive must be a boolean.");
    }
    const result = await garageServices.setGarageStatus(
      String(req.params.id || ""),
      req.body.isActive,
      req.user!.id,
    );
    return sendOk(
      res,
      result,
      req.body.isActive ? "Garage enabled." : "Garage disabled.",
    );
  } catch (error) { next(error); }
};

export default { createGarage, getAllGarages, getMyGarages, getGarage, updateGarage, deleteGarage, reviewGarage, setGarageStatus };

