import { NextFunction, Request, Response } from "express";
import { BadRequestError, ValidationError } from "../../utils/errors";
import { IAddVehicleType } from "./vehicle.interface";
import { sendCreated, sendOk } from "../../utils/sendResponse";
import vehicleTypeServices, { IUpdateVehicleType } from "./vehicle.service";
import { AttachmentKind, VehicleStatus } from "../../../generated/prisma/enums";
import { assertGarageScope, resolveGarageScope } from "../../utils/access";
import attachmentServices from "../attachment/attachment.service";

const actor = (req: Request) => ({ id: req.user!.id, role: req.user!.role, garageId: req.user!.garageId });

const addVehicleType = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { nameBn, nameEn, garageId, isActive, sortOrder, status } = req.body;
    const enterById = (req as any).user?.id || req.body.enterById;

    if (req.body.image) {
      throw new BadRequestError("External vehicle image URLs are not accepted. Upload a file instead.");
    }
    const image = req.file?.path;
    if (!req.file) {
      throw new BadRequestError("A vehicle photo upload is required.");
    }

    if (!nameBn || !nameEn || !garageId) {
      throw new BadRequestError(
        "Bengali name, English name, and garageId are required.",
      );
    }

    if (!enterById) {
      throw new BadRequestError(
        "Authenticated user ID (enterById) is required.",
      );
    }

    if (status && !Object.values(VehicleStatus).includes(status)) {
      throw new ValidationError(
        `Invalid vehicle status. Allowed values: ${Object.values(VehicleStatus).join(", ")}`,
      );
    }

    const scopedGarageId = resolveGarageScope(actor(req), garageId);
    if (!scopedGarageId) throw new BadRequestError("garageId is required.");

    const payload: IAddVehicleType = {
      nameBn,
      nameEn,
      garageId: scopedGarageId,
      enterById,
      image: image || "",
      ...(isActive !== undefined && {
        isActive: isActive === true || isActive === "true",
      }),
      ...(sortOrder !== undefined && {
        sortOrder: Number(sortOrder),
      }),
      ...(status && { status }),
    };

    const result = await vehicleTypeServices.addVehicleType(payload);
    if (req.file) {
      await attachmentServices.createFileAttachment(
        {
          entityType: "VEHICLE",
          entityId: result.id,
          kind: AttachmentKind.PHOTO,
          file: req.file,
          uploadedById: req.user!.id,
          isPublic: true,
        },
        actor(req),
      );
    }

    return sendCreated(res, result, "Vehicle type added successfully.");
  } catch (error) {
    console.log("Error: ", error);
    next(error);
  }
};

const getAllVehicleTypes = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { search, isActive, garageId } = req.query;

    const scopedGarageId = resolveGarageScope(
      actor(req),
      typeof garageId === "string" ? garageId : undefined,
    );
    const filters = {
      ...(typeof search === "string" && { search }),
      ...(scopedGarageId && { garageId: scopedGarageId }),
      ...(isActive !== undefined && { isActive: isActive === "true" }),
    };

    const result = await vehicleTypeServices.getAllVehicleTypes(filters);

    return sendOk(res, result, "Vehicle types retrieved successfully.");
  } catch (error) {
    console.log("Error: ", error);
    next(error);
  }
};

const getVehicleTypesByGarageId = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { garageId } = req.params;

    if (!garageId) {
      throw new BadRequestError("Garage ID is required.");
    }

    resolveGarageScope(actor(req), garageId);

    const result =
      await vehicleTypeServices.getVehicleTypesByGarageId(garageId);

    return sendOk(res, result, "Garage vehicle types retrieved successfully.");
  } catch (error) {
    console.log("Error: ", error);
    next(error);
  }
};

const getVehicleTypeById = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;

    if (!id) {
      throw new BadRequestError("Vehicle type ID is required.");
    }

    const result = await vehicleTypeServices.getVehicleTypeById(id);
    assertGarageScope(actor(req), result.garageId);

    return sendOk(res, result, "Vehicle type retrieved successfully.");
  } catch (error) {
    console.log("Error: ", error);
    next(error);
  }
};

const updateVehicleType = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;
    const { nameBn, nameEn, isActive, sortOrder, status } = req.body;
    const updatedById = (req as any).user?.id || req.body.updatedById;

    if (req.body.image) {
      throw new BadRequestError("External vehicle image URLs are not accepted. Upload a file instead.");
    }
    const image = req.file?.path;

    if (!id) {
      throw new BadRequestError("Vehicle type ID is required.");
    }

    if (!updatedById) {
      throw new BadRequestError(
        "Authenticated user ID (updatedById) is required.",
      );
    }

    const current = await vehicleTypeServices.getVehicleTypeById(id);
    assertGarageScope(actor(req), current.garageId);


    if (status && !Object.values(VehicleStatus).includes(status)) {
      throw new ValidationError(
        `Invalid vehicle status. Allowed values: ${Object.values(VehicleStatus).join(", ")}`,
      );
    }

    const payload: IUpdateVehicleType = {
      updatedById,
      ...(nameBn !== undefined && { nameBn }),
      ...(nameEn !== undefined && { nameEn }),
      ...(image !== undefined && { image }),
      ...(isActive !== undefined && {
        isActive: isActive === true || isActive === "true",
      }),
      ...(sortOrder !== undefined && {
        sortOrder: Number(sortOrder),
      }),
      ...(status && { status }),
    };

    const result = await vehicleTypeServices.updateVehicleType(id, payload);
    if (req.file) {
      await attachmentServices.createFileAttachment(
        {
          entityType: "VEHICLE",
          entityId: result.id,
          kind: AttachmentKind.PHOTO,
          file: req.file,
          uploadedById: req.user!.id,
          isPublic: true,
        },
        actor(req),
      );
    }

    return sendOk(res, result, "Vehicle type updated successfully.");
  } catch (error) {
    console.log("Error: ", error);
    next(error);
  }
};

const deleteVehicleType = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;

    if (!id) {
      throw new BadRequestError("Vehicle type ID is required.");
    }

    const current = await vehicleTypeServices.getVehicleTypeById(id);
    assertGarageScope(actor(req), current.garageId);

    const result = await vehicleTypeServices.deleteVehicleType(id, req.user!.id);

    return sendOk(res, result, "Vehicle type deleted successfully.");
  } catch (error) {
    console.log("Error: ", error);
    next(error);
  }
};

const vehicleTypeController = {
  addVehicleType,
  getAllVehicleTypes,
  getVehicleTypesByGarageId,
  getVehicleTypeById,
  updateVehicleType,
  deleteVehicleType,
};

export default vehicleTypeController;
