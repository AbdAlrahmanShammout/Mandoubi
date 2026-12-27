import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsBoolean, IsDateString, IsEnum, IsInt, IsOptional, IsString, Matches, MaxLength, Min, MinLength, ValidateIf } from 'class-validator';
import { MONEY_PATTERN } from '@/modules/product/constants/money.constant';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';
import { ProductCategory } from '@/modules/product/enum/product-category.enum';
import { ProductAvailability } from '@/modules/product/enum/product-availability.enum';
import { ProductStatus } from '@/modules/product/enum/product-status.enum';

/**
 * Product fields an administrator can change. Warehouse quantities are separate.
 */
export class UpdateProductRequestDto {
  @ApiPropertyOptional({ description: 'Product name', example: 'Paracetamol 500' })
  @IsOptional()
  @IsString()
  @MinLength(2)
  @MaxLength(160)
  name?: string;
  @ApiPropertyOptional({ description: 'Product barcode. Empty clears it.', example: '6281000000001' })
  @IsOptional()
  @IsString()
  @MaxLength(64)
  barcode?: string;
  @ApiPropertyOptional({ description: 'Selected manufacturer', example: 1 })
  @IsOptional()
  @IsInt()
  @Min(1)
  manufacturerId?: number;
  @ApiPropertyOptional({ description: 'Active ingredient', example: 'Paracetamol' })
  @IsOptional()
  @IsString()
  @MinLength(2)
  @MaxLength(200)
  activeIngredient?: string;
  @ApiPropertyOptional({ description: 'Product description. Empty clears it.', example: 'الاسم التجاري: باراسيتامول\nالعيار: 500 MG\nالتركيب: Paracetamol\nالشكل: أقراص' })
  @IsOptional()
  @IsString()
  @MaxLength(4000)
  description?: string;
  @ApiPropertyOptional({ description: 'Product image address. Null clears it.', example: 'https://cdn.example.com/paracetamol.png', nullable: true })
  @IsOptional()
  @ValidateIf((_, value: unknown) => value !== null)
  @IsString()
  @MaxLength(500)
  imageUrl?: string | null;
  @ApiPropertyOptional({ description: 'Minimum quantity that can be ordered', example: 1 })
  @IsOptional()
  @IsInt()
  @Min(1)
  minimumOrderQuantity?: number;
  @ApiPropertyOptional({ description: 'Maximum paid quantity that can be ordered', example: 100 })
  @IsOptional()
  @IsInt()
  @Min(1)
  maximumOrderQuantity?: number;
  @ApiPropertyOptional({ description: 'Primary-warehouse quantity that shows a limited-stock alert', example: 5 })
  @IsOptional()
  @IsInt()
  @Min(0)
  lowQuantityThreshold?: number;
  @ApiPropertyOptional({ description: 'Whether the product can currently be ordered', enum: ProductAvailability, example: ProductAvailability.AVAILABLE })
  @IsOptional()
  @IsEnum(ProductAvailability)
  availability?: ProductAvailability;
  @ApiPropertyOptional({ description: 'Whether ordering this product is enabled', enum: ProductStatus, example: ProductStatus.ACTIVE })
  @IsOptional()
  @IsEnum(ProductStatus)
  status?: ProductStatus;
  @ApiPropertyOptional({ description: 'Pharmacy selling price in US dollars. Null clears it.', example: '2.50', nullable: true })
  @IsOptional()
  @ValidateIf((_, value: unknown) => value !== null)
  @IsString()
  @Matches(MONEY_PATTERN)
  pharmacyPriceUsd?: string | null;
  @ApiPropertyOptional({ description: 'Pharmacy selling price in Syrian pounds. Null clears it.', example: '40000', nullable: true })
  @IsOptional()
  @ValidateIf((_, value: unknown) => value !== null)
  @IsString()
  @Matches(MONEY_PATTERN)
  pharmacyPriceSyp?: string | null;
  @ApiPropertyOptional({ description: 'Suggested consumer price in US dollars. Null clears it.', example: '3.00', nullable: true })
  @IsOptional()
  @ValidateIf((_, value: unknown) => value !== null)
  @IsString()
  @Matches(MONEY_PATTERN)
  consumerPriceUsd?: string | null;
  @ApiPropertyOptional({ description: 'Suggested consumer price in Syrian pounds. Null clears it.', example: '50000', nullable: true })
  @IsOptional()
  @ValidateIf((_, value: unknown) => value !== null)
  @IsString()
  @Matches(MONEY_PATTERN)
  consumerPriceSyp?: string | null;
  @ApiPropertyOptional({ description: 'Calculate Syrian-pound prices from the exchange rate', example: true })
  @IsOptional()
  @IsBoolean()
  calculateSypFromRate?: boolean;
  @ApiPropertyOptional({ description: 'Currency recorded on invoices', enum: InvoiceCurrency, example: InvoiceCurrency.SYP })
  @IsOptional()
  @IsEnum(InvoiceCurrency)
  invoiceCurrency?: InvoiceCurrency;
  @ApiPropertyOptional({ description: 'Product category', enum: ProductCategory, example: ProductCategory.FOREIGN_MEDICINE })
  @IsOptional()
  @IsEnum(ProductCategory)
  category?: ProductCategory;
  @ApiPropertyOptional({ description: 'Whether this product has an offer', example: true })
  @IsOptional()
  @IsBoolean()
  offerActive?: boolean;
  @ApiPropertyOptional({ description: 'Paid units required for the offer', example: 4 })
  @IsOptional()
  @IsInt()
  @Min(1)
  offerPaidUnits?: number;
  @ApiPropertyOptional({ description: 'Free units granted by the offer', example: 1 })
  @IsOptional()
  @IsInt()
  @Min(1)
  offerFreeUnits?: number;
  @ApiPropertyOptional({ description: 'Offer start date', example: '2026-11-01T00:00:00.000Z' })
  @IsOptional()
  @IsDateString()
  offerStartsAt?: string;
  @ApiPropertyOptional({ description: 'Offer end date', example: '2026-12-01T00:00:00.000Z' })
  @IsOptional()
  @IsDateString()
  offerEndsAt?: string;
}
