/**
 * Joins the structured pharmacy address into the single line older screens still show.
 */
export function composePharmacyAddress(input: {
  readonly governorateName: string;
  readonly areaName: string;
  readonly addressDetail: string;
}): string {
  return `${input.governorateName}، ${input.areaName}، ${input.addressDetail}`;
}
