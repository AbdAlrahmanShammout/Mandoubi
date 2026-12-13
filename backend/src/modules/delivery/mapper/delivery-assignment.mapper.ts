import { InternalException } from '@/common/exceptions/internal.exception';
import { DeliveryAssignmentEntity } from '@/modules/delivery/entity/delivery-assignment.entity';
import { DeliveryAssignmentType } from '@/modules/delivery/types/delivery-assignment-schema.type';
import { InvoiceMapper } from '@/modules/invoice/mapper/invoice.mapper';
import { InvoiceType } from '@/modules/invoice/types/invoice-details-schema.type';
import { PharmacyMapper } from '@/modules/pharmacy/mapper/pharmacy.mapper';

/**
 * Maps an assignment row to the domain entity.
 */
export class DeliveryAssignmentMapper {
  /**
   * Copies the assignment, the order invoices, and the pharmacy to visit.
   */
  static toEntity(payload: DeliveryAssignmentType): DeliveryAssignmentEntity {
    const order = payload.order;
    const pharmacy = order?.pharmacy;
    if (!order || !pharmacy || !order.invoices) {
      throw new InternalException('The delivery assignment relations were not loaded');
    }
    const assignment = new DeliveryAssignmentEntity({
      id: payload.id,
      orderId: payload.orderId,
      driverId: payload.driverId,
      assignedByUserId: payload.assignedByUserId,
      createdAt: payload.createdAt,
      updatedAt: payload.updatedAt,
    });
    assignment.invoices = order.invoices.map((invoice) => InvoiceMapper.toEntity(invoice as InvoiceType));
    assignment.pharmacy = PharmacyMapper.toEntity(pharmacy);
    return assignment;
  }
}
