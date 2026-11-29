import { UserRole } from "../../generated/prisma/enums";
import { ForbiddenError } from "./errors";

export type AuthActor = {
  id: string;
  role: string;
  garageId?: string | null;
};

export const isElevated = (actor: AuthActor) =>
  [UserRole.ADMIN, UserRole.SUPER_ADMIN].includes(actor.role as UserRole);

export const resolveGarageScope = (
  actor: AuthActor,
  requestedGarageId?: string,
) => {
  if (isElevated(actor)) return requestedGarageId;
  if (!actor.garageId) {
    throw new ForbiddenError("No garage is assigned to this account.");
  }
  if (requestedGarageId && requestedGarageId !== actor.garageId) {
    throw new ForbiddenError("You cannot access another garage.");
  }
  return actor.garageId;
};

export const assertGarageScope = (actor: AuthActor, resourceGarageId: string) => {
  if (!isElevated(actor) && actor.garageId !== resourceGarageId) {
    throw new ForbiddenError("You cannot access another garage's resource.");
  }
};

