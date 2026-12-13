import { Injectable } from '@nestjs/common';
import { ConflictException } from '@/common/exceptions/conflict.exception';
import { TransactionContext } from '@/common/base/transaction-context';
import { rethrowConflict, resolvePrismaClient } from '@/providers/database/prisma/prisma-client.resolver';
import { PrismaProviderService } from '@/providers/database/prisma/prisma-provider.service';
import { CreateDeliveryAssignmentRepoInput, CreateDeliveryEventRepoInput, DriverTripSource } from '@/modules/delivery/defs/delivery-repository.defs';
import { DeliveryAssignmentEntity } from '@/modules/delivery/entity/delivery-assignment.entity';
import { DeliveryEventEntity } from '@/modules/delivery/entity/delivery-event.entity';
import { DeliveryAssignmentMapper } from '@/modules/delivery/mapper/delivery-assignment.mapper';
import { DeliveryEventMapper } from '@/modules/delivery/mapper/delivery-event.mapper';
import { DeliveryRepository } from '@/modules/delivery/repository/delivery.repository';
import { deliveryAssignmentInclude } from '@/modules/delivery/types/delivery-assignment.include';

const OPEN_INVOICE_STATUSES = ['APPROVED', 'ASSIGNED', 'OUT_FOR_DELIVERY'] as const;

/**
 * Prisma storage for order assignments and append-only delivery events.
 */
@Injectable()
export class DeliveryPrismaRepository extends DeliveryRepository {
  constructor(private readonly prisma: PrismaProviderService) {
    super();
  }
  /** Inserts one assignment on the given transaction when one is open. */
  async createAssignment(input: CreateDeliveryAssignmentRepoInput, context?: TransactionContext): Promise<DeliveryAssignmentEntity> {
    const client = resolvePrismaClient(this.prisma, context);
    try {
      const result = await client.deliveryAssignment.create({ data: input, include: deliveryAssignmentInclude });
      return DeliveryAssignmentMapper.toEntity(result);
    } catch (error) {
      rethrowConflict(error, alreadyAssigned());
    }
  }
  /** Loads one assignment with the pharmacy and the order invoices. */
  async findByOrderId(orderId: number, context?: TransactionContext): Promise<DeliveryAssignmentEntity | null> {
    const client = resolvePrismaClient(this.prisma, context);
    const result = await client.deliveryAssignment.findUnique({ where: { orderId }, include: deliveryAssignmentInclude });
    return result ? DeliveryAssignmentMapper.toEntity(result) : null;
  }
  /** Lists assignments that still have an invoice waiting for a result. */
  async listOpenByDriverId(driverId: number): Promise<DeliveryAssignmentEntity[]> {
    const results = await this.prisma.deliveryAssignment.findMany({
      where: { driverId, order: { invoices: { some: { status: { in: [...OPEN_INVOICE_STATUSES] } } } } },
      include: deliveryAssignmentInclude,
      orderBy: { id: 'asc' },
    });
    return results.map((result) => DeliveryAssignmentMapper.toEntity(result));
  }
  /** Lists every assignment given to one driver, oldest first. */
  async listByDriverId(driverId: number): Promise<DeliveryAssignmentEntity[]> {
    const results = await this.prisma.deliveryAssignment.findMany({ where: { driverId }, include: deliveryAssignmentInclude, orderBy: { id: 'asc' } });
    return results.map((result) => DeliveryAssignmentMapper.toEntity(result));
  }
  /** Uses the latest delivery time, and the assignment time when the driver has not recorded a result. */
  async listTripsByDriverId(driverId: number): Promise<DriverTripSource[]> {
    const results = await this.prisma.deliveryAssignment.findMany({
      where: { driverId },
      select: { orderId: true, createdAt: true, events: { select: { occurredAt: true }, orderBy: { id: 'desc' }, take: 1 } },
    });
    return results.map((result) => ({ orderId: result.orderId, occurredAt: result.events[0]?.occurredAt ?? result.createdAt }));
  }
  /** Updates the driver on the assignment that already belongs to the order. */
  async reassign(input: { readonly orderId: number; readonly driverId: number; readonly assignedByUserId: number }, context: TransactionContext): Promise<boolean> {
    const client = resolvePrismaClient(this.prisma, context);
    const updated = await client.deliveryAssignment.updateMany({ where: { orderId: input.orderId }, data: { driverId: input.driverId, assignedByUserId: input.assignedByUserId } });
    return updated.count === 1;
  }
  /** Inserts one event and does not update older events. */
  async appendEvent(input: CreateDeliveryEventRepoInput, context?: TransactionContext): Promise<DeliveryEventEntity> {
    const client = resolvePrismaClient(this.prisma, context);
    const result = await client.deliveryEvent.create({ data: input });
    return DeliveryEventMapper.toEntity(result);
  }
  /** Loads the newest result for one invoice, including one recorded on an earlier attempt. */
  async findLatestEventByInvoiceId(invoiceId: number, context?: TransactionContext): Promise<DeliveryEventEntity | null> {
    const client = resolvePrismaClient(this.prisma, context);
    const result = await client.deliveryEvent.findFirst({ where: { invoiceId }, orderBy: { id: 'desc' } });
    return result ? DeliveryEventMapper.toEntity(result) : null;
  }
}

function alreadyAssigned(): ConflictException {
  return new ConflictException({ message: 'This order already has a driver', code: 'ORDER_ALREADY_ASSIGNED' });
}
