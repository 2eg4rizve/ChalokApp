import { auth } from "../../lib/auth";
import { prisma } from "../../lib/prisma";
import { ConflictError, NotFoundError } from "../../utils/errors";
import { IGarageReq, IGarageUpdateReq, ISignUpData } from "./user.interface";
import { UserRole } from "../../../generated/prisma/enums";

const registerUser = async (data: ISignUpData, headers: any) => {
  // Check if user already exists
  const existingUser = await prisma.user.findUnique({
    where: { email: data.email },
  });

  if (existingUser) {
    throw new ConflictError(
      "This email is already registered. Please login or use a different email.",
    );
  }

  const response = await auth.api.signUpEmail({
    body: {
      email: data.email ?? "",
      password: data.password,
      name: data.name,
      nameBn: data.nameBn,
      phone: data.phone,
      role: "USER",
      status: "ACTIVE",
    },
    headers: headers,
  });

  return {
    message:
      "Registration successful! Please check your email to verify your account.",
    data: response,
  };
};

const getAllUsers = async (key: string) => {
  if (!key) {
    throw Error("Unauthorize access!");
  }
  const data = await prisma.user.findMany();

  return data;
};

const listUsers = async (filters?: {
  search?: string;
  role?: UserRole;
  status?: string;
  garageId?: string;
}) => prisma.user.findMany({
  where: {
    ...(filters?.role && { role: filters.role }),
    ...(filters?.status && { status: filters.status }),
    ...(filters?.garageId && { garageId: filters.garageId }),
    ...(filters?.search && {
      OR: [
        { name: { contains: filters.search, mode: "insensitive" } },
        { nameBn: { contains: filters.search, mode: "insensitive" } },
        { email: { contains: filters.search, mode: "insensitive" } },
        { phone: { contains: filters.search } },
      ],
    }),
  },
  select: {
    id: true,
    name: true,
    nameBn: true,
    email: true,
    phone: true,
    image: true,
    role: true,
    status: true,
    garageId: true,
    emailVerified: true,
    createdAt: true,
    garage: { select: { id: true, nameEn: true, nameBn: true, code: true } },
  },
  orderBy: { createdAt: "desc" },
});

const getMyProfile = async (id: string) => {
  const user = await prisma.user.findUnique({
    where: { id },
    select: {
      id: true,
      name: true,
      nameBn: true,
      email: true,
      phone: true,
      image: true,
      role: true,
      status: true,
      garageId: true,
      emailVerified: true,
      createdAt: true,
      updatedAt: true,
      garage: true,
      enteredGarages: {
        where: { deletedAt: null },
        orderBy: { createdAt: "desc" },
      },
    },
  });
  if (!user) throw new NotFoundError("User not found.");
  return user;
};

const updateMyProfile = async (
  id: string,
  payload: { name?: string; nameBn?: string; phone?: string },
) => {
  if (payload.phone) {
    const duplicate = await prisma.user.findFirst({
      where: { phone: payload.phone, id: { not: id } },
      select: { id: true },
    });
    if (duplicate) throw new ConflictError("Phone number is already in use.");
  }
  return prisma.user.update({
    where: { id },
    data: payload,
    select: {
      id: true, name: true, nameBn: true, email: true, phone: true,
      image: true, role: true, status: true, garageId: true, updatedAt: true,
    },
  });
};

const updateUserAccess = async (
  id: string,
  payload: { role?: UserRole; status?: string; garageId?: string | null },
) => {
  const user = await prisma.user.findUnique({ where: { id }, select: { id: true } });
  if (!user) throw new NotFoundError("User not found.");
  if (payload.garageId) {
    const garage = await prisma.garage.findFirst({
      where: { id: payload.garageId, deletedAt: null, isVerified: true },
      select: { id: true },
    });
    if (!garage) throw new NotFoundError("Verified garage not found.");
  }
  return prisma.user.update({
    where: { id },
    data: payload,
    select: { id: true, name: true, email: true, phone: true, role: true, status: true, garageId: true },
  });
};

const updateProfilePic = async (id: string, image: string) => {
  const isExist = await prisma.user.findUnique({
    where: { id },
    select: { id: true },
  });

  if (!isExist) {
    throw new NotFoundError("User not found!");
  }

  const result = await prisma.user.update({
    where: { id },
    data: {
      image,
    },
  });

  return result;
};

const garageRequest = async (payload: IGarageReq) => {
  const { enterById, ...garageData } = payload;

  const result = await prisma.garage.create({
    data: {
      ...garageData,
      isActive: false,
      isVerified: false,
      enterById,
      updatedById: enterById,
    },
  });

  return result;
};

const updateGarage = async (
  garageId: string,
  payload: IGarageUpdateReq,
  updatedById: string,
) => {
  const { isActive: _isActive, isVerified: _isVerified, ...safePayload } = payload;
  const garage = await prisma.garage.findUnique({
    where: {
      id: garageId,
      deletedAt: null,
    },
    select: {
      enterById: true,
    },
  });

  if (!garage) {
    throw new Error("Garage not found!");
  }

  if (garage.enterById !== updatedById) {
    throw new Error("You can't update this garage!");
  }

  const result = await prisma.garage.update({
    where: {
      id: garageId,
    },
    data: {
      ...safePayload,
      updatedById,
    },
  });

  return result;
};

const garageReqList = async () => {
  return await prisma.garage.findMany({
    where: {
      isVerified: false,
      deletedAt: null,
    },
    orderBy: {
      createdAt: "desc",
    },
  });
};

const garageApproval = async (
  garageId: string,
  isActive: number,
  updatedById: string,
  approvalRemarks?: string,
) => {
  const isExist = await prisma.garage.findUnique({
    where: { id: garageId },
    select: { id: true },
  });
  const isExistUser = await prisma.user.findUnique({
    where: { id: updatedById },
    select: { id: true },
  });

  if (!isExist || !isExistUser) {
    throw new NotFoundError("Garage or user not found!");
  }

  return prisma.$transaction(async (tx) => {
    const garage = await tx.garage.update({
      where: { id: garageId },
      data: {
        isVerified: isActive == 1,
        isActive: isActive == 1,
        updatedById,
        approvalRemarks: approvalRemarks ?? "",
      },
    });
    if (isActive == 1) {
      await tx.user.update({
        where: { id: garage.enterById },
        data: { role: UserRole.GARAGE_WONER, garageId },
      });
    }
    return garage;
  });
};

const UserService = {
  registerUser,
  getAllUsers,
  listUsers,
  getMyProfile,
  updateMyProfile,
  updateUserAccess,
  updateProfilePic,
  garageRequest,
  updateGarage,
  garageReqList,
  garageApproval,
};
export default UserService;
