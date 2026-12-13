/**
 * A seeded governorate and area a pharmacy account can point at.
 */
export interface PharmacyPlace {
  readonly governorateId: number;
  readonly areaId: number;
  readonly governorateName: string;
  readonly areaName: string;
}

/**
 * Builds a unique 09 number. The slot keeps several accounts in one test apart.
 */
export function syrianMobile(seed: string, slot: number): string {
  const base = seed.replace(/\D/g, '').padStart(7, '0').slice(-7);
  return `09${slot}${base}`;
}

/**
 * Loads Damascus, or the first governorate, and one of its areas.
 */
export async function loadPharmacyPlace(baseUrl: string, adminToken: string): Promise<PharmacyPlace> {
  const response = await fetch(`${baseUrl}/admin/governorates`, {
    headers: { authorization: `Bearer ${adminToken}` },
  });
  if (!response.ok) {
    throw new Error(`Governorates failed with status ${response.status}`);
  }
  const governorates = await response.json() as { id: number; name: string }[];
  const damascus = governorates.find((item) => item.name === 'دمشق') ?? governorates[0];
  if (!damascus) {
    throw new Error('No governorate is available');
  }
  const areasResponse = await fetch(`${baseUrl}/admin/governorates/${damascus.id}/areas`, {
    headers: { authorization: `Bearer ${adminToken}` },
  });
  if (!areasResponse.ok) {
    throw new Error(`Areas failed with status ${areasResponse.status}`);
  }
  const areas = await areasResponse.json() as { id: number; name: string }[];
  const area = areas.find((item) => item.name === 'المزة') ?? areas[0];
  if (!area) {
    throw new Error('No area is available');
  }
  return { governorateId: damascus.id, areaId: area.id, governorateName: damascus.name, areaName: area.name };
}

/**
 * Profile body for POST /admin/pharmacies.
 */
export function pharmacyAccountBody(input: {
  readonly name: string;
  readonly mobileNumber: string;
  readonly password: string;
  readonly place: PharmacyPlace;
  readonly addressDetail?: string;
  readonly licenseHolderName?: string;
}): {
  readonly name: string;
  readonly licenseHolderName: string;
  readonly mobileNumber: string;
  readonly governorateId: number;
  readonly areaId: number;
  readonly addressDetail: string;
  readonly password: string;
} {
  return {
    name: input.name,
    licenseHolderName: input.licenseHolderName ?? input.name,
    mobileNumber: input.mobileNumber,
    governorateId: input.place.governorateId,
    areaId: input.place.areaId,
    addressDetail: input.addressDetail ?? 'بناء ١، طابق ١، شارع بغداد',
    password: input.password,
  };
}
