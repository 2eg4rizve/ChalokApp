import UserService from "./user.service";
import { NextFunction, Request, Response } from "express";
import { sendCreated, sendOk, sendResponse } from "../../utils/sendResponse";
import { BadRequestError, ValidationError } from "../../utils/errors";
import { AttachmentKind, UserRole } from "../../../generated/prisma/enums";
import menuPermissionServices from "../menuPermission/menuPermission.service";
import notificationServices from "../notification/notification.service";
import attachmentServices from "../attachment/attachment.service";

const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const superAdminKey = process.env.SUPER_ADMIN_KEY;

const registerUser = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { name, phone, email, password } = req.body;

    if (!name || !phone || !password || !email) {
      throw new BadRequestError(
        "First name, phone, eamil and password are required",
      );
    }

    if (typeof password !== "string" || password.length < 8) {
      throw new ValidationError("Password must be at least 8 characters");
    }

    if (!emailRegex.test(email)) {
      throw new ValidationError("Invalid email format");
    }

    const result = await UserService.registerUser(req.body, req.headers);

    return sendCreated(
      res,
      result,
      "Registration successful! Please check your email to verify your account.",
    );
  } catch (error) {
    console.log("Error: ", error);
    next(error);
  }
};

const getAllUsers = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const { key } = req.params;
    if (!key || key !== superAdminKey) {
      throw new BadRequestError("Bad request!");
    }
    const data = await UserService.getAllUsers(key);

    sendOk(res, data, "Get all users.");
  } catch (error) {
    console.log(error);
    next(error);
  }
};

const listUsers = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const { search, role, status, garageId } = req.query;
    if (role && !Object.values(UserRole).includes(role as UserRole)) {
      throw new ValidationError(`Invalid role. Allowed: ${Object.values(UserRole).join(", ")}`);
    }
    const data = await UserService.listUsers({
      ...(typeof search === "string" && { search }),
      ...(typeof role === "string" && { role: role as UserRole }),
      ...(typeof status === "string" && { status }),
      ...(typeof garageId === "string" && { garageId }),
    });
    return sendOk(res, data, "Users retrieved successfully.");
  } catch (error) { next(error); }
};

const getMyProfile = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const data = await UserService.getMyProfile(req.user!.id);
    return sendOk(res, data, "Profile retrieved successfully.");
  } catch (error) { next(error); }
};

const bootstrap = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const [profile, navigation, notifications] = await Promise.all([
      UserService.getMyProfile(req.user!.id),
      menuPermissionServices.getEffectiveUserNavigation(
        req.user!.id,
        req.user!.role as UserRole,
      ),
      notificationServices.getUnreadCount(req.user!.id),
    ]);
    return sendOk(
      res,
      { profile, navigation, notifications },
      "Application bootstrap data retrieved successfully.",
    );
  } catch (error) { next(error); }
};

const updateMyProfile = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const { name, nameBn, phone } = req.body;
    if (name !== undefined && String(name).trim().length < 2) {
      throw new ValidationError("Name must be at least 2 characters.");
    }
    const data = await UserService.updateMyProfile(req.user!.id, {
      ...(name !== undefined && { name: String(name).trim() }),
      ...(nameBn !== undefined && { nameBn: String(nameBn).trim() }),
      ...(phone !== undefined && { phone: String(phone).trim() }),
    });
    return sendOk(res, data, "Profile updated successfully.");
  } catch (error) { next(error); }
};

const updateUserAccess = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const { role, status, garageId } = req.body;
    if (role && !Object.values(UserRole).includes(role as UserRole)) {
      throw new ValidationError(`Invalid role. Allowed: ${Object.values(UserRole).join(", ")}`);
    }
    const data = await UserService.updateUserAccess(String(req.params.id || ""), {
      ...(role !== undefined && { role: role as UserRole }),
      ...(status !== undefined && { status: String(status) }),
      ...(garageId !== undefined && { garageId: garageId || null }),
    });
    return sendOk(res, data, "User access updated successfully.");
  } catch (error) { next(error); }
};

const updateProfilePic = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const user = req.user;

    if (!user?.id) {
      return sendResponse(res, {
        success: false,
        statusCode: 401,
        message: "Unauthorized - Login required",
      });
    }

    const image = req.file;

    if (!image || !image.path) {
      throw new BadRequestError("Profile image is required");
    }

    const result = await UserService.updateProfilePic(user.id, image?.path);
    await attachmentServices.createFileAttachment(
      {
        entityType: "USER",
        entityId: user.id,
        kind: AttachmentKind.PHOTO,
        file: image,
        uploadedById: user.id,
        isPublic: true,
      },
      { id: user.id, role: user.role, garageId: user.garageId },
    );

    return sendOk(res, result, "Profile picture updated successfully");
  } catch (error) {
    next(error);
  }
};

const garageRequest = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const user = req.user;

    if (!user?.id) {
      return sendResponse(res, {
        success: false,
        statusCode: 401,
        message: "Unauthorized - Login required",
      });
    }

    if (req.body.logoUrl) {
      throw new BadRequestError("External garage logo URLs are not accepted. Upload a file instead.");
    }
    const image = req.file;
    if (image && image.path) {
      req.body.logoUrl = image?.path;
    }

    if (!req.body.nameBn || !req.body.nameEn || !req.body.logoUrl || !req.body.location) {
      throw new BadRequestError("nameBn, nameEn, logo and location are required.");
    }

    if (req.body) {
      const result = await UserService.garageRequest({
        ...req.body,
        enterById: user.id,
      });
      await attachmentServices.createFileAttachment(
        {
          entityType: "GARAGE",
          entityId: result.id,
          kind: AttachmentKind.PHOTO,
          file: image!,
          uploadedById: user.id,
          isPublic: true,
        },
        { id: user.id, role: user.role, garageId: user.garageId },
      );

      return sendOk(res, result, "Garage Request Send.");
    }
  } catch (error) {
    next(error);
  }
};

const updateGarage = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const user = req.user;

    if (!user?.id) {
      return sendResponse(res, {
        success: false,
        statusCode: 401,
        message: "Unauthorized - Login required",
      });
    }

    if (req.body.logoUrl) {
      throw new BadRequestError("External garage logo URLs are not accepted. Upload a file instead.");
    }
    const image = req.file;
    if (image && image.path) {
      req.body.logoUrl = image?.path;
    }

    const { garageId } = req.params;

    if (!garageId || !user?.id) {
      throw new BadRequestError("Garage ID and updated by ID are required");
    }

    const result = await UserService.updateGarage(garageId, req.body, user?.id);
    if (image) {
      await attachmentServices.createFileAttachment(
        {
          entityType: "GARAGE",
          entityId: result.id,
          kind: AttachmentKind.PHOTO,
          file: image,
          uploadedById: user.id,
          isPublic: true,
        },
        { id: user.id, role: user.role, garageId: user.garageId },
      );
    }

    return sendOk(res, result, "Garage Request Send.");
  } catch (error) {
    next(error);
  }
};

const garageReqList = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const user = req.user;

    if (!user?.id) {
      return sendResponse(res, {
        success: false,
        statusCode: 401,
        message: "Unauthorized - Login required",
      });
    }

    const data = await UserService.garageReqList();

    return sendOk(res, data, "Garage Request List.");
  } catch (error) {
    next(error);
  }
};
const garageApproval = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const user = req.user;

    if (!user?.id) {
      return sendResponse(res, {
        success: false,
        statusCode: 401,
        message: "Unauthorized - Login required",
      });
    }

    const { garageId, isActive, approvalRemarks } = req.body;

    if (!garageId) {
      throw new BadRequestError("Garage ID and updated by ID are required");
    }

    const data = await UserService.garageApproval(
      garageId,
      isActive,
      user.id,
      approvalRemarks,
    );

    return sendOk(
      res,
      data,
      `Garage ${isActive == 1 ? "Approved!" : "Rejected!"}`,
    );
  } catch (error) {
    next(error);
  }
};

export const UserController = {
  registerUser,
  getAllUsers,
  listUsers,
  getMyProfile,
  bootstrap,
  updateMyProfile,
  updateUserAccess,
  updateProfilePic,
  garageRequest,
  updateGarage,
  garageReqList,
  garageApproval,
};
