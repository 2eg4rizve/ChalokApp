import { UserRole } from "../../../generated/prisma/enums";
import { prisma } from "../../lib/prisma";
import {
  ConflictError,
  ForbiddenError,
  NotFoundError,
} from "../../utils/errors";
import { ICreateGarage, IUpdateGarage } from "./garage.interface";

type Actor = { id: string; role: string; garageId?: string | null };

const ensureUnique = async (
  payload: { slug?: string; code?: string },
  excludeId?: string,
) => {
  if (!payload.slug && !payload.code) return;
  const duplicate = await prisma.garage.findFirst({
    where: {
      ...(excludeId && { id: { not: excludeId } }),
      OR: [
        ...(payload.slug ? [{ slug: payload.slug }] : []),
        ...(payload.code ? [{ code: payload.code }] : []),
      ],
    },
    select: { id: true },
  });
  if (duplicate) throw new ConflictError("Garage slug or code already exists.");
};

const createGarage = async (payload: ICreateGarage) => {
  const existing = await prisma.garage.findFirst({
    where: { enterById: payload.enterById, deletedAt: null },
    select: { id: true, isVerified: true, approvalRemarks: true },
  });
  if (existing) {
    if (existing.isVerified || !existing.approvalRemarks) {
      throw new ConflictError(
        existing.isVerified
          ? "This account already owns a garage."
          : "A garage request is already pending review.",
      );
    }
    await ensureUnique(payload, existing.id);
    return prisma.garage.update({
      where: { id: existing.id },
      data: {
        ...payload,
        isActive: false,
        isVerified: false,
        approvalRemarks: null,
        updatedById: payload.enterById,
      },
    });
  }
  await ensureUnique(payload);
  return prisma.garage.create({
    data: {
      ...payload,
      updatedById: payload.enterById,
      isActive: false,
      isVerified: false,
    },
  });
};

const getAllGarages = async (filters?: {
  search?: string;
  isActive?: boolean;
  isVerified?: boolean;
}) => {
  const { search, isActive, isVerified } = filters || {};
  return prisma.garage.findMany({
    where: {
      deletedAt: null,
      ...(typeof isActive === "boolean" && { isActive }),
      ...(typeof isVerified === "boolean" && { isVerified }),
      ...(search && {
        OR: [
          { nameEn: { contains: search, mode: "insensitive" } },
          { nameBn: { contains: search, mode: "insensitive" } },
          { code: { contains: search, mode: "insensitive" } },
          { location: { contains: search, mode: "insensitive" } },
        ],
      }),
    },
    include: {
      _count: { select: { drivers: true, vehicles: true, movements: true } },
      enterBy: { select: { id: true, name: true, email: true, phone: true } },
    },
    orderBy: [{ sortOrder: "asc" }, { createdAt: "desc" }],
  });
};

const getMyGarages = async (userId: string, assignedGarageId?: string | null) =>
  prisma.garage.findMany({
    where: {
      deletedAt: null,
      OR: [
        { enterById: userId },
        ...(assignedGarageId ? [{ id: assignedGarageId }] : []),
      ],
    },
    include: {
      _count: { select: { drivers: true, vehicles: true, movements: true } },
    },
    orderBy: { createdAt: "desc" },
  });

const getGarageById = async (id: string) => {
  const garage = await prisma.garage.findFirst({
    where: { id, deletedAt: null },
    include: {
      _count: { select: { drivers: true, vehicles: true, movements: true } },
      enterBy: { select: { id: true, name: true, email: true, phone: true } },
    },
  });
  if (!garage) throw new NotFoundError("Garage not found.");
  return garage;
};

const assertGarageAccess = async (id: string, actor: Actor) => {
  const garage = await getGarageById(id);
  const elevated =
    actor.role === UserRole.ADMIN || actor.role === UserRole.SUPER_ADMIN;
  if (!elevated && garage.enterById !== actor.id && actor.garageId !== id) {
    throw new ForbiddenError("You do not have access to this garage.");
  }
  return garage;
};

const updateGarage = async (id: string, payload: IUpdateGarage, actor: Actor) => {
  await assertGarageAccess(id, actor);
  await ensureUnique(payload, id);
  return prisma.garage.update({
    where: { id },
    data: payload,
  });
};

const deleteGarage = async (id: string, actor: Actor) => {
  await assertGarageAccess(id, actor);
  const activeMovement = await prisma.vehicleMovement.findFirst({
    where: { garageId: id, status: "OUT", deletedAt: null },
    select: { id: true },
  });
  if (activeMovement) {
    throw new ConflictError("A garage with active trips cannot be deleted.");
  }
  return prisma.$transaction(async (tx) => {
    await tx.user.updateMany({ where: { garageId: id }, data: { garageId: null } });
    return tx.garage.update({
      where: { id },
      data: {
        deletedAt: new Date(),
        isActive: false,
        updatedById: actor.id,
      },
    });
  });
};

const reviewGarage = async (
  id: string,
  approved: boolean,
  reviewerId: string,
  approvalRemarks?: string,
) => {
  const garage = await getGarageById(id);
  return prisma.$transaction(async (tx) => {
    const updated = await tx.garage.update({
      where: { id },
      data: {
        isVerified: approved,
        isActive: approved,
        approvalRemarks: approved
          ? approvalRemarks?.trim() || null
          : approvalRemarks?.trim() || "Rejected by reviewer.",
        updatedById: reviewerId,
      },
    });
    if (approved) {
      await tx.user.update({
        where: { id: garage.enterById },
        data: { role: UserRole.GARAGE_WONER, garageId: id },
      });
    } else {
      await tx.user.update({
        where: { id: garage.enterById },
        data: { role: UserRole.USER, garageId: null },
      });
    }
    return updated;
  });
};

const setGarageStatus = async (
  id: string,
  isActive: boolean,
  reviewerId: string,
) => {
  const garage = await getGarageById(id);
  if (!garage.isVerified && isActive) {
    throw new ConflictError("An unverified garage cannot be enabled.");
  }
  return prisma.garage.update({
    where: { id },
    data: { isActive, updatedById: reviewerId },
  });
};

export default {
  createGarage,
  getAllGarages,
  getMyGarages,
  getGarageById,
  assertGarageAccess,
  updateGarage,
  deleteGarage,
  reviewGarage,
  setGarageStatus,
};

