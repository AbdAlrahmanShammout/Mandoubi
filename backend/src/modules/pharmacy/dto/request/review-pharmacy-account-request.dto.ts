import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import { IsEnum, IsString, MaxLength, MinLength, ValidateIf } from 'class-validator';
import { PharmacyReviewDecision } from '@/modules/pharmacy/enum/pharmacy-review-decision.enum';

/**
 * Approval, or a rejection that must include a reason.
 */
export class ReviewPharmacyAccountRequestDto {
  @ApiProperty({ description: 'Approve or reject the application', enum: PharmacyReviewDecision })
  @IsEnum(PharmacyReviewDecision)
  decision!: PharmacyReviewDecision;
  @ApiPropertyOptional({ description: 'Required when the decision is REJECT', example: 'الرخصة غير واضحة' })
  @ValidateIf((body: ReviewPharmacyAccountRequestDto) => body.decision === PharmacyReviewDecision.REJECT)
  @IsString()
  @MinLength(2)
  @MaxLength(500)
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  reason?: string;
}
