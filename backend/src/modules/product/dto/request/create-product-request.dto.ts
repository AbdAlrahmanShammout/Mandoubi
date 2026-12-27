import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { ArrayMinSize, IsBoolean, IsDateString, IsEnum, IsInt, IsOptional, IsString, Matches, MaxLength, Min, MinLength, ValidateIf, ValidateNested } from 'class-validator';
import { MONEY_PATTERN } from '@/modules/product/constants/money.constant';
import { ProductStockRequestDto } from '@/modules/product/dto/request/product-stock-request.dto';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';
import { ProductCategory } from '@/modules/product/enum/product-category.enum';

/**
 * Product opened by an administrator, including its warehouse quantities.
 */
export class CreateProductRequestDto {
  @ApiProperty({ description: 'Product name', example: 'Paracetamol 500' })
  @IsString()
  @MinLength(2)
  @MaxLength(160)
  name!: string;
  @ApiPropertyOptional({ description: 'Product barcode. Empty when the product has none.', example: '6281000000001' })
  @IsOptional()
  @IsString()
  @MaxLength(64)
  barcode?: string;
  @ApiProperty({ description: 'Selected manufacturer', example: 1 })
  @IsInt()
  @Min(1)
  manufacturerId!: number;
  @ApiProperty({ description: 'Active ingredient', example: 'Paracetamol' })
  @IsString()
  @MinLength(2)
  @MaxLength(200)
  activeIngredient!: string;
  @ApiPropertyOptional({ description: 'Product description. Empty when none is supplied.', example: 'الاسم التجاري: باراسيتامول\nالعيار: 500 MG\nالتركيب: Paracetamol\nالشكل: أقراص' })
  @IsOptional()
  @IsString()
  @MaxLength(4000)
  description?: string;
  @ApiPropertyOptional({ description: 'Product image address', example: 'https://cdn.example.com/paracetamol.png' })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  imageUrl?: string;
  @ApiProperty({ description: 'Minimum quantity that can be ordered', example: 1 })
  @IsInt()
  @Min(1)
  minimumOrderQuantity!: number;
  @ApiProperty({ description: 'Maximum paid quantity that can be ordered', example: 100 })
  @IsInt()
  @Min(1)
  maximumOrderQuantity!: number;
  @ApiProperty({ description: 'Primary-warehouse quantity that shows a limited-stock alert', example: 5 })
  @IsInt()
  @Min(0)
  lowQuantityThreshold!: number;
  @ApiPropertyOptional({ description: 'Pharmacy selling price in US dollars. Required when the invoice currency is USD, or when Syrian-pound prices are calculated from the rate.', example: '2.50', nullable: true })
  @IsOptional()
  @ValidateIf((_, value: unknown) => value !== null)
  @IsString()
  @Matches(MONEY_PATTERN)
  pharmacyPriceUsd?: string | null;
  @ApiPropertyOptional({ description: 'Pharmacy selling price in Syrian pounds. Required when the invoice currency is SYP and calculation is off.', example: '40000', nullable: true })
  @IsOptional()
  @ValidateIf((_, value: unknown) => value !== null)
  @IsString()
  @Matches(MONEY_PATTERN)
  pharmacyPriceSyp?: string | null;
  @ApiPropertyOptional({ description: 'Suggested consumer price in US dollars. Required when the invoice currency is USD, or when Syrian-pound prices are calculated from the rate.', example: '3.00', nullable: true })
  @IsOptional()
  @ValidateIf((_, value: unknown) => value !== null)
  @IsString()
  @Matches(MONEY_PATTERN)
  consumerPriceUsd?: string | null;
  @ApiPropertyOptional({ description: 'Suggested consumer price in Syrian pounds. Required when the invoice currency is SYP and calculation is off.', example: '50000', nullable: true })
  @IsOptional()
  @ValidateIf((_, value: unknown) => value !== null)
  @IsString()
  @Matches(MONEY_PATTERN)
  consumerPriceSyp?: string | null;
  @ApiPropertyOptional({ description: 'Calculate Syrian-pound prices from the exchange rate', example: false })
  @IsOptional()
  @IsBoolean()
  calculateSypFromRate?: boolean;
  @ApiPropertyOptional({ description: 'Currency recorded on invoices. Defaults to the Syrian pound.', enum: InvoiceCurrency, example: InvoiceCurrency.SYP })
  @IsOptional()
  @IsEnum(InvoiceCurrency)
  invoiceCurrency?: InvoiceCurrency;
  @ApiProperty({ description: 'Product category', enum: ProductCategory, example: ProductCategory.NATIONAL_MEDICINE })
  @IsEnum(ProductCategory)
  category!: ProductCategory;
  @ApiPropertyOptional({ description: 'Whether this product has an offer', example: false })
  @IsOptional()
  @IsBoolean()
  offerActive?: boolean;
  @ApiPropertyOptional({ description: 'Paid units required for the offer', example: 4 })
  @ValidateIf((dto: CreateProductRequestDto) => dto.offerActive === true)
  @IsInt()
  @Min(1)
  offerPaidUnits?: number;
  @ApiPropertyOptional({ description: 'Free units granted by the offer', example: 1 })
  @ValidateIf((dto: CreateProductRequestDto) => dto.offerActive === true)
  @IsInt()
  @Min(1)
  offerFreeUnits?: number;
  @ApiPropertyOptional({ description: 'Offer start date', example: '2026-11-01T00:00:00.000Z' })
  @ValidateIf((dto: CreateProductRequestDto) => dto.offerActive === true)
  @IsDateString()
  offerStartsAt?: string;
  @ApiPropertyOptional({ description: 'Offer end date', example: '2026-12-01T00:00:00.000Z' })
  @ValidateIf((dto: CreateProductRequestDto) => dto.offerActive === true)
  @IsDateString()
  offerEndsAt?: string;
  @ApiProperty({ description: 'Warehouse quantities. One warehouse is primary.', type: [ProductStockRequestDto] })
  @ArrayMinSize(1)
  @ValidateNested({ each: true })
  @Type(() => ProductStockRequestDto)
  stocks!: ProductStockRequestDto[];
}
