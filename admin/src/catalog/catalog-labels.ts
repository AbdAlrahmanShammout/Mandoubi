import type { ProductCategory } from '@/api/api-types';

export const CATEGORY_OPTIONS: readonly { readonly value: ProductCategory; readonly label: string }[] = [
  { value: 'NATIONAL_MEDICINE', label: 'أدوية وطنية' },
  { value: 'FOREIGN_MEDICINE', label: 'أدوية أجنبية' },
  { value: 'ACCESSORY', label: 'إكسسوارات' },
];

/**
 * Arabic label for a product category.
 */
export function categoryLabel(category: ProductCategory): string {
  return CATEGORY_OPTIONS.find((option) => option.value === category)?.label ?? category;
}
