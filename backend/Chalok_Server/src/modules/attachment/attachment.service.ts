import {
  AttachmentKind,
  AttachmentStatus,
  UserRole,
} from "../../../generated/prisma/enums";
import { prisma } from "../../lib/prisma";
import { ForbiddenError, NotFoundError } from "../../utils/errors";

type Actor = { id: string; role: string; garageId?: string | null };

const elevated = (actor: Actor) =>
  [UserRole.ADMIN, UserRole.SUPER_ADMIN].includes(actor.role as UserRole);

const assertEntityAccess = async (
  entityType: string,
  entityId: string,
  actor: Actor,
) => {
  if (elevated(actor)) return;
  const type = entityType.toUpperCase();
  let garageId: string | null | undefined;
  let ownerId: string | undefined;

  if (type === "USER") ownerId = entityId;
  else if (type === "GARAGE") {
    const row = await prisma.garage.findFirst({ where: { id: entityId, deletedAt: null } });
    if (!row) throw new NotFoundError("Garage not found.");
    garageId = row.id;
    ownerId = row.enterById;
  } else if (type === "DRIVER") {
    const row = await prisma.driver.findFirst({ where: { id: entityId, deletedAt: null } });
    if (!row) throw new NotFoundError("Driver not found.");
    garageId = row.garageId;
  } else if (type === "VEHICLE") {
    const row = await prisma.vehicleType.findUnique({ where: { id: entityId } });
    if (!row) throw new NotFoundError("Vehicle not found.");
    garageId = row.garageId;
  } else if (type === "MOVEMENT") {
    const row = await prisma.vehicleMovement.findFirst({ where: { id: entityId, deletedAt: null } });
    if (!row) throw new NotFoundError("Movement not found.");
    garageId = row.garageId;
  } else {
    throw new NotFoundError("Unsupported attachment entity type.");
  }

  if (ownerId !== actor.id && garageId !== actor.garageId) {
    throw new ForbiddenError("You do not have access to this entity's files.");
  }
};

const createAttachment = async (payload: {
  entityType: string;
  entityId: string;
  kind: AttachmentKind;
  fileKey: string;
  fileUrl: string;
  fileName: string;
  mimeType: string;
  sizeBytes: number;
  isPublic: boolean;
  uploadedById: string;
}, actor: Actor) => {
  await assertEntityAccess(payload.entityType, payload.entityId, actor);
  return prisma.attachment.create({
    data: { ...payload, status: AttachmentStatus.UPLOADED },
  });
};

const listEntityAttachments = async (
  entityType: string,
  entityId: string,
  actor: Actor,
) => {
  await assertEntityAccess(entityType, entityId, actor);
  return prisma.attachment.findMany({
    where: { entityType: entityType.toUpperCase(), entityId, deletedAt: null },
    orderBy: [{ sortOrder: "asc" }, { createdAt: "desc" }],
  });
};

const updateStatus = async (
  id: string,
  status: AttachmentStatus,
) => {
  const row = await prisma.attachment.findFirst({ where: { id, deletedAt: null } });
  if (!row) throw new NotFoundError("Attachment not found.");
  return prisma.attachment.update({ where: { id }, data: { status } });
};

const deleteAttachment = async (id: string, actor: Actor) => {
  const row = await prisma.attachment.findFirst({ where: { id, deletedAt: null } });
  if (!row) throw new NotFoundError("Attachment not found.");
  if (!elevated(actor) && row.uploadedById !== actor.id) {
    throw new ForbiddenError("You cannot delete this attachment.");
  }
  return prisma.attachment.update({
    where: { id },
    data: { deletedAt: new Date(), status: AttachmentStatus.DELETED },
  });
};

export default { createAttachment, listEntityAttachments, updateStatus, deleteAttachment };

