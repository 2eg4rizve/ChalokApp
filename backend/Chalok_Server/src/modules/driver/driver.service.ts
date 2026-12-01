import { prisma } from "../../lib/prisma";
import { ConflictError, NotFoundError } from "../../utils/errors";
import { AttachmentStatus } from "../../../generated/prisma/enums";
import { IAddDriver, IDriverAttachmentInput } from "./driver.interface";

export interface IUpdateDriver extends Partial<Omit<IAddDriver, "enterById">> {
  updatedById: string; // Required by Prisma schema
}

const validateGarage = async (garageId: string) => {
  const garage = await prisma.garage.findFirst({
    where: {
      id: garageId,
      deletedAt: null,
    },
    select: {
      id: true,
    },
  });

  if (!garage) {
    throw new NotFoundError("Garage not found.");
  }

  return garage;
};

const addDriver = async (
  payload: IAddDriver,
  attachments: IDriverAttachmentInput[],
) => {
  const { nominee, enterById, ...driverData } = payload;

  // Validate Garage
  await validateGarage(driverData.garageId);

  // Check for existing driver with the same unique NID number
  if (driverData.nidNumber) {
    const existingDriver = await prisma.driver.findUnique({
      where: { nidNumber: driverData.nidNumber },
    });

    if (existingDriver) {
      throw new ConflictError("A driver with this NID number already exists.");
    }
  }

  const existingNominee = await prisma.driverNominee.findUnique({
    where: { nidNumber: nominee.nidNumber },
    select: { id: true },
  });
  if (existingNominee) {
    throw new ConflictError("A Nominee with this NID number already exists.");
  }

  return prisma.$transaction(async (tx) => {
    const driver = await tx.driver.create({
      data: {
        ...driverData,
        enterById,
        updatedById: enterById,
        nominee: { create: nominee },
      },
      include: { nominee: true },
    });

    if (!driver.nominee) {
      throw new Error("Nominee creation failed.");
    }

    if (attachments.length) {
      await tx.attachment.createMany({
        data: attachments.map((attachment) => ({
          entityType: attachment.target,
          entityId:
            attachment.target === "DRIVER" ? driver.id : driver.nominee!.id,
          kind: attachment.kind,
          fileKey: attachment.fileKey,
          fileUrl: attachment.fileUrl,
          fileName: attachment.fileName,
          mimeType: attachment.mimeType,
          sizeBytes: attachment.sizeBytes,
          uploadedById: attachment.uploadedById,
          status: AttachmentStatus.UPLOADED,
          isPublic: false,
        })),
      });
    }

    return driver;
  });
};

const getAllDrivers = async (filters?: {
  search?: string;
  isActive?: boolean;
  isVerified?: boolean;
  isAvailable?: boolean;
  garageId?: string;
}) => {
  const { search, isActive, isVerified, isAvailable, garageId } = filters || {};

  return await prisma.driver.findMany({
    where: {
      deletedAt: null, // Exclude soft-deleted records
      ...(garageId && { garageId }),
      ...(typeof isActive === "boolean" && { isActive }),
      ...(typeof isVerified === "boolean" && { isVerified }),
      ...(typeof isAvailable === "boolean" && { isAvailable }),
      ...(search && {
        OR: [
          { nameEn: { contains: search, mode: "insensitive" } },
          { nameBn: { contains: search, mode: "insensitive" } },
          { phone: { contains: search } },
          { nidNumber: { contains: search } },
          { licenseNo: { contains: search, mode: "insensitive" } },
        ],
      }),
    },
    include: {
      nominee: true,
      garageInfo: true,
    },
    orderBy: [{ sortOrder: "asc" }, { createdAt: "desc" }],
  });
};

const getDriverById = async (id: string) => {
  const driver = await prisma.driver.findFirst({
    where: {
      id,
      deletedAt: null,
    },
    include: {
      nominee: true,
      garageInfo: true,

      enterBy: {
        select: {
          id: true,
          name: true,
          email: true,
        },
      },

      updatedBy: {
        select: {
          id: true,
          name: true,
          email: true,
        },
      },
    },
  });

  if (!driver) {
    throw new NotFoundError("Driver not found.");
  }

  return driver;
};

const getDriverByGarageId = async (id: string) => {
  const isExistGarage = await prisma.garage.findUnique({
    where: { id },
  });

  if (!isExistGarage) {
    throw new NotFoundError("Garage not found.");
  }

  const drivers = await prisma.driver.findMany({
    where: {
      garageId: id,
      deletedAt: null,
    },
    include: {
      nominee: true,
      garageInfo: true,
      enterBy: {
        select: {
          id: true,
          name: true,
          email: true,
        },
      },
      updatedBy: {
        select: {
          id: true,
          name: true,
          email: true,
        },
      },
    },
    orderBy: [{ sortOrder: "asc" }, { createdAt: "desc" }],
  });

  return drivers;
};

const updateDriver = async (id: string, payload: IUpdateDriver) => {
  const { nominee, updatedById, ...driverData } = payload;

  // Check driver exists
  const existingDriver = await prisma.driver.findFirst({
    where: {
      id,
      deletedAt: null,
    },
  });

  if (!existingDriver) {
    throw new NotFoundError("Driver not found.");
  }

  // Validate Garage if garageId is being updated
  if (driverData.garageId && driverData.garageId !== existingDriver.garageId) {
    await validateGarage(driverData.garageId);
  }

  // Check NID uniqueness
  if (
    driverData.nidNumber &&
    driverData.nidNumber !== existingDriver.nidNumber
  ) {
    const duplicateNid = await prisma.driver.findUnique({
      where: {
        nidNumber: driverData.nidNumber,
      },
    });

    if (duplicateNid) {
      throw new ConflictError(
        "Another driver is already registered with this NID.",
      );
    }
  }

  if (nominee?.nidNumber) {
    const duplicateNomineeNid = await prisma.driverNominee.findFirst({
      where: {
        nidNumber: nominee.nidNumber,
        driverId: { not: id },
      },
      select: { id: true },
    });
    if (duplicateNomineeNid) {
      throw new ConflictError(
        "Another Nominee is already registered with this NID.",
      );
    }
  }

  return await prisma.driver.update({
    where: { id },
    data: {
      ...driverData,
      updatedById,

      ...(nominee && {
        nominee: {
          upsert: {
            create: nominee,
            update: nominee,
          },
        },
      }),
    },
    include: {
      nominee: true,
      garageInfo: true,
    },
  });
};

const deleteDriver = async (id: string, updatedById: string) => {
  const existingDriver = await prisma.driver.findFirst({
    where: { id, deletedAt: null },
  });

  if (!existingDriver) {
    throw new NotFoundError("Driver not found.");
  }

  // Soft delete to preserve audit history
  return await prisma.driver.update({
    where: { id },
    data: {
      deletedAt: new Date(),
      isActive: false,
      isAvailable: false,
      updatedById,
    },
  });
};

const driverServices = {
  addDriver,
  getAllDrivers,
  getDriverById,
  getDriverByGarageId,
  updateDriver,
  deleteDriver,
};

export default driverServices;
