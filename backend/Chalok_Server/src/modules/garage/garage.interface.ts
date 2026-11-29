export interface ICreateGarage {
  nameBn: string;
  nameEn: string;
  logoUrl: string;
  location: string;
  slug?: string;
  code?: string;
  phone?: string;
  email?: string;
  description?: string;
  address?: string;
  latitude?: number;
  longitude?: number;
  enterById: string;
}

export interface IUpdateGarage extends Partial<
  Omit<ICreateGarage, "enterById">
> {
  updatedById: string;
}

