import { NextFunction, Request, Response } from "express";
import { sendCreated, sendOk } from "../../utils/sendResponse";
import { BadRequestError, ValidationError } from "../../utils/errors";
import { IAddDriver, IDriverNominee } from "./driver.interface";
import driverServices, { IUpdateDriver } from "./driver.service";
import { assertGarageScope, resolveGarageScope } from "../../utils/access";
import { AttachmentKind } from "../../../generated/prisma/enums";
import attachmentServices from "../attachment/attachment.service";

const actor = (req: Request) => ({ id: req.user!.id, role: req.user!.role, garageId: req.user!.garageId });

const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const booleanValue = (value: unknown) =>
  value === undefined ? undefined : value === true || value === "true";
const numberValue = (value: unknown) => {
  if (value === undefined || value === "") return undefined;
  const parsed = Number(value);
  if (!Number.isFinite(parsed)) throw new ValidationError("sortOrder must be a number.");
  return parsed;
};
const ratingValue = (value: unknown) => {
  const parsed = Number(value);
  if (!Number.isFinite(parsed) || parsed < 0 || parsed > 5) {
    throw new ValidationError("rating must be between 0 and 5.");
  }
  return parsed;
};

const parseNominee = (value: unknown) => {
  if (!value) return undefined;
  if (typeof value === "object") return value as IDriverNominee;
  if (typeof value === "string") {
    try {
      const parsed = JSON.parse(value);
      if (parsed && typeof parsed === "object") return parsed as IDriverNominee;
    } catch {
      throw new ValidationError("nominee must be a valid JSON object.");
    }
  }
  throw new ValidationError("nominee must be an object.");
};

const driverAssetFields = [
  "photoUrl",
  "nidFrontUrl",
  "nidBackUrl",
  "licenseFrontUrl",
  "licenseBackUrl",
] as const;
const nomineeAssetFields = ["photoUrl", "nidFrontUrl", "nidBackUrl"] as const;

const rejectExternalAssetUrls = (
  body: Record<string, unknown>,
  nominee?: IDriverNominee,
) => {
  if (driverAssetFields.some((field) => Boolean(body[field]))) {
    throw new BadRequestError(
      "External Driver asset URLs are not accepted. Upload files instead.",
    );
  }
  if (nominee && nomineeAssetFields.some((field) => Boolean(nominee[field]))) {
    throw new BadRequestError(
      "External Nominee asset URLs are not accepted. Upload files instead.",
    );
  }
};

const saveDriverAttachments = async (
  req: Request,
  result: { id: string; nominee?: { id: string } | null },
) => {
  const files = (req.files || {}) as Record<string, Express.Multer.File[]>;
  const definitions: Array<{
    field: string;
    entityType: "DRIVER" | "NOMINEE";
    entityId: string | undefined;
    kind: AttachmentKind;
  }> = [
    { field: "photoUrl", entityType: "DRIVER", entityId: result.id, kind: AttachmentKind.PHOTO },
    { field: "nidFrontUrl", entityType: "DRIVER", entityId: result.id, kind: AttachmentKind.NID_FRONT },
    { field: "nidBackUrl", entityType: "DRIVER", entityId: result.id, kind: AttachmentKind.NID_BACK },
    { field: "licenseFrontUrl", entityType: "DRIVER", entityId: result.id, kind: AttachmentKind.LICENSE_FRONT },
    { field: "licenseBackUrl", entityType: "DRIVER", entityId: result.id, kind: AttachmentKind.LICENSE_BACK },
    { field: "nomineePhotoUrl", entityType: "NOMINEE", entityId: result.nominee?.id, kind: AttachmentKind.PHOTO },
    { field: "nomineeNidFrontUrl", entityType: "NOMINEE", entityId: result.nominee?.id, kind: AttachmentKind.NID_FRONT },
    { field: "nomineeNidBackUrl", entityType: "NOMINEE", entityId: result.nominee?.id, kind: AttachmentKind.NID_BACK },
  ];
  await Promise.all(
    definitions.map(async (definition) => {
      const file = files[definition.field]?.[0];
      if (!file || !definition.entityId) return;
      await attachmentServices.createFileAttachment(
        {
          entityType: definition.entityType,
          entityId: definition.entityId,
          kind: definition.kind,
          file,
          uploadedById: req.user!.id,
        },
        actor(req),
      );
    }),
  );
};

const uploadedDriverFiles = (req: Request, nominee?: IDriverNominee) => {
  const files = (req.files || {}) as Record<string, Express.Multer.File[]>;
  const firstPath = (key: string) => files[key]?.[0]?.path;
  const main = {
    ...(firstPath("photoUrl") && { photoUrl: firstPath("photoUrl") }),
    ...(firstPath("nidFrontUrl") && { nidFrontUrl: firstPath("nidFrontUrl") }),
    ...(firstPath("nidBackUrl") && { nidBackUrl: firstPath("nidBackUrl") }),
    ...(firstPath("licenseFrontUrl") && { licenseFrontUrl: firstPath("licenseFrontUrl") }),
    ...(firstPath("licenseBackUrl") && { licenseBackUrl: firstPath("licenseBackUrl") }),
  };
  const nomineeFiles = {
    ...(firstPath("nomineePhotoUrl") && { photoUrl: firstPath("nomineePhotoUrl") }),
    ...(firstPath("nomineeNidFrontUrl") && { nidFrontUrl: firstPath("nomineeNidFrontUrl") }),
    ...(firstPath("nomineeNidBackUrl") && { nidBackUrl: firstPath("nomineeNidBackUrl") }),
  };
  return {
    main,
    nominee: nominee || Object.keys(nomineeFiles).length
      ? { ...(nominee || {}), ...nomineeFiles }
      : undefined,
  };
};

const addDriver = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const {
      nameBn,
      nameEn,
      phone,
      email,
      licenseExpiry,
      dateOfBirth,
      nominee: rawNominee,
    } = req.body;
    const nominee = parseNominee(rawNominee);
    rejectExternalAssetUrls(req.body, nominee);
    const uploads = uploadedDriverFiles(req, nominee);

    // Extract authenticated user ID (adjust if your auth middleware uses req.user?.userId or req.body.enterById)
    const enterById = (req as any).user?.id || req.body.enterById;

    if (!nameBn || !nameEn || !phone) {
      throw new BadRequestError(
        "Driver Bengali name, English name, and phone number are required.",
      );
    }

    if (!enterById) {
      throw new BadRequestError(
        "Authenticated user ID (enterById) is required.",
      );
    }

    if (email && !emailRegex.test(email)) {
      throw new ValidationError("Invalid email format.");
    }

    // Validate and parse Date fields if provided as ISO strings
    let parsedLicenseExpiry: Date | undefined;
    if (licenseExpiry) {
      parsedLicenseExpiry = new Date(licenseExpiry);
      if (isNaN(parsedLicenseExpiry.getTime())) {
        throw new ValidationError("Invalid license expiry date format.");
      }
    }

    let parsedDateOfBirth: Date | undefined;
    if (dateOfBirth) {
      parsedDateOfBirth = new Date(dateOfBirth);
      if (isNaN(parsedDateOfBirth.getTime())) {
        throw new ValidationError("Invalid date of birth format.");
      }
    }

    // Validate required fields on nested nominee if nominee object is passed
    if (uploads.nominee) {
      if (!uploads.nominee.nameBn || !uploads.nominee.nameEn || !uploads.nominee.relation) {
        throw new BadRequestError(
          "Nominee Bengali name, English name, and relation are required.",
        );
      }
    }

    const scopedGarageId = resolveGarageScope(actor(req), req.body.garageId);
    if (!scopedGarageId) throw new BadRequestError("garageId is required.");

    const driverBody = { ...req.body };
    delete driverBody.nominee;
    delete driverBody.licenseExpiry;
    delete driverBody.dateOfBirth;
    delete driverBody.rating;
    for (const field of driverAssetFields) delete driverBody[field];
    const payload: IAddDriver = {
      ...driverBody,
      ...uploads.main,
      ...(uploads.nominee && { nominee: uploads.nominee }),
      ...(req.body.isActive !== undefined && { isActive: booleanValue(req.body.isActive) }),
      ...(req.body.isVerified !== undefined && { isVerified: booleanValue(req.body.isVerified) }),
      ...(req.body.isAvailable !== undefined && { isAvailable: booleanValue(req.body.isAvailable) }),
      ...(req.body.sortOrder !== undefined && { sortOrder: numberValue(req.body.sortOrder) }),
      ...(req.body.rating !== undefined && req.body.rating !== "" && { rating: ratingValue(req.body.rating) }),
      garageId: scopedGarageId,
      enterById,
      ...(parsedLicenseExpiry && { licenseExpiry: parsedLicenseExpiry }),
      ...(parsedDateOfBirth && { dateOfBirth: parsedDateOfBirth }),
    };

    const result = await driverServices.addDriver(payload);
    await saveDriverAttachments(req, result);

    return sendCreated(res, result, "Driver added successfully.");
  } catch (error) {
    console.log("Error: ", error);
    next(error);
  }
};

const getAllDrivers = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { search, isActive, isVerified, isAvailable, garageId } = req.query;
    const scopedGarageId = resolveGarageScope(
      actor(req),
      typeof garageId === "string" ? garageId : undefined,
    );

    const filters = {
      ...(typeof search === "string" && { search }),
      ...(isActive !== undefined && { isActive: isActive === "true" }),
      ...(isVerified !== undefined && { isVerified: isVerified === "true" }),
      ...(isAvailable !== undefined && { isAvailable: isAvailable === "true" }),
      ...(scopedGarageId && { garageId: scopedGarageId }),
    };

    const result = await driverServices.getAllDrivers(filters);

    return sendOk(res, result, "Drivers retrieved successfully.");
  } catch (error) {
    console.log("Error: ", error);
    next(error);
  }
};

const getDriverById = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;

    if (!id) {
      throw new BadRequestError("Driver ID is required.");
    }

    const result = await driverServices.getDriverById(id);
    assertGarageScope(actor(req), result.garageId);

    return sendOk(res, result, "Driver retrieved successfully.");
  } catch (error) {
    console.log("Error: ", error);
    next(error);
  }
};

const getDriverByGarageId = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;

    if (!id) {
      throw new BadRequestError("Garage ID is required.");
    }

    resolveGarageScope(actor(req), id);

    const result = await driverServices.getDriverByGarageId(id);

    return sendOk(res, result, "Garage drivers retrieved successfully.");
  } catch (error) {
    console.log("Error: ", error);
    next(error);
  }
};

const updateDriver = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;
    const { email, licenseExpiry, dateOfBirth, nominee: rawNominee } = req.body;
    const nominee = parseNominee(rawNominee);
    rejectExternalAssetUrls(req.body, nominee);
    const uploads = uploadedDriverFiles(req, nominee);
    const updatedById = (req as any).user?.id || req.body.updatedById;

    if (!id) {
      throw new BadRequestError("Driver ID is required.");
    }

    if (!updatedById) {
      throw new BadRequestError(
        "Authenticated user ID (updatedById) is required.",
      );
    }

    if (email && !emailRegex.test(email)) {
      throw new ValidationError("Invalid email format.");
    }

    let parsedLicenseExpiry: Date | undefined;
    if (licenseExpiry) {
      parsedLicenseExpiry = new Date(licenseExpiry);
      if (isNaN(parsedLicenseExpiry.getTime())) {
        throw new ValidationError("Invalid license expiry date format.");
      }
    }

    let parsedDateOfBirth: Date | undefined;
    if (dateOfBirth) {
      parsedDateOfBirth = new Date(dateOfBirth);
      if (isNaN(parsedDateOfBirth.getTime())) {
        throw new ValidationError("Invalid date of birth format.");
      }
    }

    if (uploads.nominee) {
      if (!uploads.nominee.nameBn || !uploads.nominee.nameEn || !uploads.nominee.relation) {
        throw new BadRequestError(
          "Nominee Bengali name, English name, and relation are required.",
        );
      }
    }

    const current = await driverServices.getDriverById(id);
    assertGarageScope(actor(req), current.garageId);

    const driverBody = { ...req.body };
    delete driverBody.nominee;
    delete driverBody.licenseExpiry;
    delete driverBody.dateOfBirth;
    delete driverBody.rating;
    for (const field of driverAssetFields) delete driverBody[field];
    const payload: IUpdateDriver = {
      ...driverBody,
      ...uploads.main,
      ...(uploads.nominee && { nominee: uploads.nominee }),
      ...(req.body.isActive !== undefined && { isActive: booleanValue(req.body.isActive) }),
      ...(req.body.isVerified !== undefined && { isVerified: booleanValue(req.body.isVerified) }),
      ...(req.body.isAvailable !== undefined && { isAvailable: booleanValue(req.body.isAvailable) }),
      ...(req.body.sortOrder !== undefined && { sortOrder: numberValue(req.body.sortOrder) }),
      ...(req.body.rating !== undefined && req.body.rating !== "" && { rating: ratingValue(req.body.rating) }),
      updatedById,
      ...(parsedLicenseExpiry && { licenseExpiry: parsedLicenseExpiry }),
      ...(parsedDateOfBirth && { dateOfBirth: parsedDateOfBirth }),
    };

    const result = await driverServices.updateDriver(id, payload);
    await saveDriverAttachments(req, result);

    return sendOk(res, result, "Driver updated successfully.");
  } catch (error) {
    console.log("Error: ", error);
    next(error);
  }
};

const deleteDriver = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;
    const updatedById = (req as any).user?.id || req.body.updatedById;

    if (!id) {
      throw new BadRequestError("Driver ID is required.");
    }

    if (!updatedById) {
      throw new BadRequestError(
        "Authenticated user ID (updatedById) is required.",
      );
    }


    const current = await driverServices.getDriverById(id);
    assertGarageScope(actor(req), current.garageId);

    const result = await driverServices.deleteDriver(id, updatedById);

    return sendOk(res, result, "Driver deleted successfully.");
  } catch (error) {
    console.log("Error: ", error);
    next(error);
  }
};

const driverController = {
  addDriver,
  getAllDrivers,
  getDriverById,
  getDriverByGarageId,
  updateDriver,
  deleteDriver,
};

export default driverController;
