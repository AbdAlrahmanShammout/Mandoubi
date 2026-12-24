import { ApiProperty } from '@nestjs/swagger';
import { BaseModelResponse } from '@/common/base/base-model.response';
import { InternalException } from '@/common/exceptions/internal.exception';
import { InvoiceEntity } from '@/modules/invoice/entity/invoice.entity';
import { InvoiceStatus } from '@/modules/invoice/enum/invoice-status.enum';
import { InvoiceItemResponse } from '@/modules/invoice/dto/response/model/invoice-item.response';
import { MoneyTotalResponse } from '@/modules/invoice/dto/response/model/money-total.response';
import { invoiceTotals } from '@/modules/invoice/helpers/invoice-totals.helper';
import { ProductCategory } from '@/modules/product/enum/product-category.enum';

/**
 * One category invoice and the lines captured at submission.
 */
export class InvoiceResponse extends BaseModelResponse {
  @ApiProperty({ example: 1 })
  readonly orderId: number;
  @ApiProperty({ enum: ProductCategory, example: ProductCategory.NATIONAL_MEDICINE })
  readonly category: ProductCategory;
  @ApiProperty({ enum: InvoiceStatus, example: InvoiceStatus.PENDING })
  readonly status: InvoiceStatus;
  @ApiProperty({ example: 1, nullable: true })
  readonly rejectionReasonId: number | null;
  @ApiProperty({ example: 'Product is out of stock', nullable: true })
  readonly rejectionReasonLabel: string | null;
  @ApiProperty({ example: 'The pharmacy asked for a later delivery', nullable: true })
  readonly customReason: string | null;
  @ApiProperty({ example: 'الكمية المتاحة أقل من المطلوب', nullable: true })
  readonly notes: string | null;
  @ApiProperty({ example: false })
  readonly isModified: boolean;
  @ApiProperty({ type: MoneyTotalResponse, isArray: true })
  readonly totals: MoneyTotalResponse[];
  @ApiProperty({ type: InvoiceItemResponse, isArray: true })
  readonly items: InvoiceItemResponse[];
  constructor(invoice: InvoiceEntity) {
    super(invoice);
    const items = requireItems(invoice);
    this.orderId = invoice.orderId;
    this.category = invoice.category;
    this.status = invoice.status;
    this.rejectionReasonId = invoice.rejectionReasonId;
    this.rejectionReasonLabel = invoice.rejectionReasonLabel;
    this.customReason = invoice.customReason;
    this.notes = invoice.notes;
    this.isModified = invoice.isModified;
    this.items = items.map((item) => new InvoiceItemResponse(item));
    this.totals = invoiceTotals(items).map((total) => new MoneyTotalResponse(total));
  }
}

function requireItems(invoice: InvoiceEntity): NonNullable<InvoiceEntity['items']> {
  if (!invoice.items) {
    throw new InternalException('The invoice lines were not loaded');
  }
  return invoice.items;
}
