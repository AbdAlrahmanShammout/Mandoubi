import { ApiPropertyOptional } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import { IsOptional, IsString, MaxLength } from 'class-validator';
import { INVOICE_NOTES_MAX_LENGTH } from '@/modules/invoice/constants/invoice-notes-max-length.constant';

/**
 * Notes written when a modified invoice is approved. Omitted when nothing changed.
 */
export class ApproveInvoiceRequestDto {
  @ApiPropertyOptional({ description: 'Reason for changing the invoice before approval', example: 'الكمية المتاحة أقل من المطلوب' })
  @IsOptional()
  @IsString()
  @MaxLength(INVOICE_NOTES_MAX_LENGTH)
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  notes?: string;
}
