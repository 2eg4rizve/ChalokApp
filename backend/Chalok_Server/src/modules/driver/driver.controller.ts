import { NextFunction, Request, Response } from "express";
import { sendCreated, sendOk } from "../../utils/sendResponse";
import { BadRequestError, ValidationError } from "../../utils/errors";
import {
  IAddDriver,
  IDriverAttachmentInput,
  IDriverNominee,
} from "./driver.interface";
import driverServices, { IUpdateDriver } from "./driver.service";
import { assertGarageScope, resolveGarageScope } from "../../utils/access";
import { AttachmentKind } from "../../../generated/prisma/enums";
import attachmentServices from "../attachment/attachment.service";
import { promises as fs } from "fs";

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

const buildAtomicAttachmentInputs = (req: Request): IDriverAttachmentInput[] => {
  const files = (req.files || {}) as Record<string, Express.Multer.File[]>;
  const definitions: Array<{
    field: string;
    target: "DRIVER" | "NOMINEE";
    kind: AttachmentKind;
  }> = [
    { field: "photoUrl", target: "DRIVER", kind: AttachmentKind.PHOTO },
    { field: "nidFrontUrl", target: "DRIVER", kind: AttachmentKind.NID_FRONT },
    { field: "nidBackUrl", target: "DRIVER", kind: AttachmentKind.NID_BACK },
    { field: "licenseFrontUrl", target: "DRIVER", kind: AttachmentKind.LICENSE_FRONT },
    { field: "licenseBackUrl", target: "DRIVER", kind: AttachmentKind.LICENSE_BACK },
    { field: "nomineePhotoUrl", target: "NOMINEE", kind: AttachmentKind.PHOTO },
    { field: "nomineeNidFrontUrl", target: "NOMINEE", kind: AttachmentKind.NID_FRONT },
    { field: "nomineeNidBackUrl", target: "NOMINEE", kind: AttachmentKind.NID_BACK },
  ];
  return definitions.flatMap((definition) => {
    const file = files[definition.field]?.[0];
    if (!file) return [];
    const fileKey = file.path.replace(/\\/g, "/");
    return [{
      target: definition.target,
      kind: definition.kind,
      fileKey,
      fileUrl: `/${fileKey}`,
      fileName: file.originalname,
      mimeType: file.mimetype,
      sizeBytes: file.size,
      uploadedById: req.user!.id,
    }];
  });
};

const cleanupUploadedFiles = async (req: Request) => {
  const files = (req.files || {}) as Record<string, Express.Multer.File[]>;
  await Promise.all(
    Object.values(files)
      .flat()
      .map((file) => fs.unlink(file.path).catch(() => undefined)),
  );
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
    const enterById = req.user!.id;

    const requiredDriverFields = {
      nameBn,
      nameEn,
      phone,
      email,
      nidNumber: req.body.nidNumber,
      address: req.body.address,
      licenseNo: req.body.licenseNo,
      licenseExpiry,
      dateOfBirth,
      gender: req.body.gender,
    };
    const missingDriverFields = Object.entries(requiredDriverFields)
      .filter(([, value]) => !String(value ?? "").trim())
      .map(([field]) => field);
    if (missingDriverFields.length) {
      throw new BadRequestError(
        `Missing required Driver fields: ${missingDriverFields.join(", ")}.`,
      );
    }
    if (!nominee) {
      throw new BadRequestError("Complete Nominee information is required.");
    }
    const requiredNomineeFields = [
      "nameBn",
      "nameEn",
      "relation",
      "phone",
      "nidNumber",
      "address",
    ] as const;
    const missingNomineeFields = requiredNomineeFields.filter(
      (field) => !String(nominee[field] ?? "").trim(),
    );
    if (missingNomineeFields.length) {
      throw new BadRequestError(
        `Missing required Nominee fields: ${missingNomineeFields.join(", ")}.`,
      );
    }

    const files = (req.files || {}) as Record<string, Express.Multer.File[]>;
    const requiredFiles = [
      "photoUrl",
      "nidFrontUrl",
      "nidBackUrl",
      "licenseFrontUrl",
      "licenseBackUrl",
      "nomineePhotoUrl",
      "nomineeNidFrontUrl",
      "nomineeNidBackUrl",
    ];
    const missingFiles = requiredFiles.filter((field) => !files[field]?.[0]);
    if (missingFiles.length) {
      throw new BadRequestError(
        `Missing required Driver/Nominee files: ${missingFiles.join(", ")}.`,
      );
    }

    if (!emailRegex.test(String(email))) {
      throw new ValidationError("Invalid email format.");
    }
    if (!/^\+?[0-9]{10,15}$/.test(String(phone).replace(/[\s-]/g, ""))) {
      throw new ValidationError("Driver phone must contain 10 to 15 digits.");
    }
    if (!/^\+?[0-9]{10,15}$/.test(String(nominee.phone).replace(/[\s-]/g, ""))) {
      throw new ValidationError("Nominee phone must contain 10 to 15 digits.");
    }
    if (!/^[0-9]{10,17}$/.test(String(req.body.nidNumber))) {
      throw new ValidationError("Driver NID must contain 10 to 17 digits.");
    }
    if (!/^[0-9]{10,17}$/.test(String(nominee.nidNumber))) {
      throw new ValidationError("Nominee NID must contain 10 to 17 digits.");
    }

    const parsedLicenseExpiry = new Date(licenseExpiry);
    if (isNaN(parsedLicenseExpiry.getTime())) {
      throw new ValidationError("Invalid license expiry date format.");
    }
    const parsedDateOfBirth = new Date(dateOfBirth);
    if (isNaN(parsedDateOfBirth.getTime()) || parsedDateOfBirth >= new Date()) {
      throw new ValidationError("Driver date of birth must be a valid past date.");
    }

    const scopedGarageId = resolveGarageScope(actor(req), req.body.garageId);
    if (!scopedGarageId) throw new BadRequestError("garageId is required.");
    const payload: IAddDriver = {
      nameBn: String(nameBn).trim(),
      nameEn: String(nameEn).trim(),
      phone: String(phone).trim(),
      email: String(email).trim().toLowerCase(),
      nidNumber: String(req.body.nidNumber).trim(),
      address: String(req.body.address).trim(),
      licenseNo: String(req.body.licenseNo).trim(),
      licenseExpiry: parsedLicenseExpiry,
      dateOfBirth: parsedDateOfBirth,
      gender: String(req.body.gender).trim(),
      photoUrl: uploads.main.photoUrl!,
      nidFrontUrl: uploads.main.nidFrontUrl!,
      nidBackUrl: uploads.main.nidBackUrl!,
      licenseFrontUrl: uploads.main.licenseFrontUrl!,
      licenseBackUrl: uploads.main.licenseBackUrl!,
      nominee: {
        nameBn: String(nominee.nameBn).trim(),
        nameEn: String(nominee.nameEn).trim(),
        relation: String(nominee.relation).trim(),
        phone: String(nominee.phone).trim(),
        nidNumber: String(nominee.nidNumber).trim(),
        address: String(nominee.address).trim(),
        photoUrl: uploads.nominee!.photoUrl!,
        nidFrontUrl: uploads.nominee!.nidFrontUrl!,
        nidBackUrl: uploads.nominee!.nidBackUrl!,
      },
      ...(req.body.isActive !== undefined && { isActive: booleanValue(req.body.isActive)! }),
      ...(req.body.isVerified !== undefined && { isVerified: booleanValue(req.body.isVerified)! }),
      ...(req.body.isAvailable !== undefined && { isAvailable: booleanValue(req.body.isAvailable)! }),
      ...(req.body.sortOrder !== undefined && { sortOrder: numberValue(req.body.sortOrder)! }),
      ...(req.body.rating !== undefined && req.body.rating !== "" && { rating: ratingValue(req.body.rating) }),
      garageId: scopedGarageId,
      enterById,
    };

    const result = await driverServices.addDriver(
      payload,
      buildAtomicAttachmentInputs(req),
    );

    return sendCreated(res, result, "Driver added successfully.");
  } catch (error) {
    await cleanupUploadedFiles(req);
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
