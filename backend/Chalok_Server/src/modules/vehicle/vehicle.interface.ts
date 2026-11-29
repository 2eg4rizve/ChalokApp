export interface IAddVehicleType {
  nameBn: string;
  nameEn: string;
  image: string;
  isActive?: boolean;
  sortOrder?: number;
  status?: "RUNNING" | "IDLE" | "MAINTENANCE" | "OUT_OF_SERVICE";
  garageId: string;
  enterById: string;
}
