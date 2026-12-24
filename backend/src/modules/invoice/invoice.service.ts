import { Injectable } from '@nestjs/common';
import { TransactionContext } from '@/common/base/transaction-context';
import { TransactionRunner } from '@/common/base/transaction-runner';
import { InvalidStateException } from '@/common/exceptions/invalid-state.exception';
import { ResourceNotFoundException } from '@/common/exceptions/resource-not-found.exception';
import { Page, normalizePage } from '@/common/paging/page';
import { CreateInvoiceRepoInput } from '@/modules/invoice/defs/invoice-repository.defs';
import { InvoiceEntity } from '@/modules/invoice/entity/invoice.entity';
import { InvoiceItemEntity } from '@/modules/invoice/entity/invoice-item.entity';
import { InvoiceStatus } from '@/modules/invoice/enum/invoice-status.enum';
import { rankRequestedProducts } from '@/modules/invoice/helpers/rank-requested-products.helper';
import { recalculateInvoiceItem } from '@/modules/invoice/helpers/recalculate-invoice-item.helper';
import { InvoiceRepository } from '@/modules/invoice/repository/invoice.repository';
import { INVOICE_NOTES_MAX_LENGTH } from '@/modules/invoice/constants/invoice-notes-max-length.constant';
import { AuditAction } from '@/modules/audit/enum/audit-action.enum';
import { AuditService } from '@/modules/audit/audit.service';
import { NotificationAudience } from '@/modules/notification/enum/notification-audience.enum';
import { NotificationKind } from '@/modules/notification/enum/notification-kind.enum';
import { invoiceApprovedCopy, invoiceRejectedCopy } from '@/modules/notification/helpers/notification-copy';
import { NotificationService } from '@/modules/notification/notification.service';
import { ProductEntity } from '@/modules/product/entity/product.entity';
import { readPharmacyAvailableQuantity } from '@/modules/product/helpers/pharmacy-product-view.helper';
import { ProductService } from '@/modules/product/product.service';
import { RejectionReasonService } from '@/modules/rejection-reason/rejection-reason.service';

/**
 * Optional reasons supplied when an invoice is rejected.
 */
interface RejectInvoiceInput {
  readonly rejectionReasonId?: number;
  readonly customReason?: string;
}

/**
 * Notes supplied when a pending invoice is approved.
 */
interface ApproveInvoiceInput {
  readonly notes?: string;
}

/**
 * Paid quantity an administrator sets on one pending invoice line.
 */
interface UpdateInvoiceItemInput {
  readonly invoiceId: number;
  readonly itemId: number;
  readonly paidQuantity: number;
}

/**
 * Category invoices created from an order, then approved or rejected one at a time.
 */
@Injectable()
export class InvoiceService {
  constructor(
    private readonly invoiceRepository: InvoiceRepository,
    private readonly productService: ProductService,
    private readonly rejectionReasonService: RejectionReasonService,
    private readonly auditService: AuditService,
    private readonly notificationService: NotificationService,
    private readonly transactionRunner: TransactionRunner,
  ) {}
  /**
   * Stores one category invoice, then reserves its snapshotted quantities.
   */
  async createInvoice(input: CreateInvoiceRepoInput, context: TransactionContext): Promise<InvoiceEntity> {
    const invoice = await this.invoiceRepository.create(input, context);
    await this.reserveItems(requireItems(invoice), context);
    return invoice;
  }
  /**
   * Loads one invoice and its snapshotted lines.
   */
  async getInvoiceById(id: number): Promise<InvoiceEntity> {
    const invoice = await this.invoiceRepository.findById(id);
    if (!invoice) {
      throw new ResourceNotFoundException('Invoice', id);
    }
    return invoice;
  }
  /**
   * Changes the paid quantity on one pending invoice line and rebuilds the snapshotted offer.
   */
  async updateInvoiceItem(input: UpdateInvoiceItemInput): Promise<InvoiceEntity> {
    return this.transactionRunner.run(async (context) => {
      const invoice = await this.requirePendingInvoice(input.invoiceId, context);
      const item = requireItem(invoice, input.itemId);
      if (item.paidQuantity === input.paidQuantity) {
        return invoice;
      }
      const recalculated = recalculateInvoiceItem({
        paidQuantity: input.paidQuantity,
        unitPrice: item.unitPrice,
        offerPaidUnits: item.offerPaidUnits,
        offerFreeUnits: item.offerFreeUnits,
      });
      const updated = await this.invoiceRepository.updateItem({ invoiceId: input.invoiceId, itemId: input.itemId, ...recalculated }, context);
      if (!updated) {
        throw new ResourceNotFoundException('Invoice item', input.itemId);
      }
      await this.adjustReservation(item, recalculated.totalQuantity, context);
      await this.requireModified(input.invoiceId, context);
      return this.requireInvoice(input.invoiceId, context);
    });
  }
  /**
   * Removes one line from a pending invoice. The last remaining line cannot be removed.
   */
  async removeInvoiceItem(invoiceId: number, itemId: number): Promise<InvoiceEntity> {
    return this.transactionRunner.run(async (context) => {
      const invoice = await this.requirePendingInvoice(invoiceId, context);
      const item = requireItem(invoice, itemId);
      if (requireItems(invoice).length === 1) {
        throw new InvalidStateException({ message: 'The last invoice line cannot be removed', code: 'INVOICE_LAST_ITEM' });
      }
      const deleted = await this.invoiceRepository.deleteItem(invoiceId, itemId, context);
      if (!deleted) {
        throw new ResourceNotFoundException('Invoice item', itemId);
      }
      await this.releaseItems([item], context);
      await this.requireModified(invoiceId, context);
      return this.requireInvoice(invoiceId, context);
    });
  }
  /**
   * Approves one pending invoice. Quantity was reserved when the order was submitted.
   */
  async approveInvoice(id: number, input: ApproveInvoiceInput, actorUserId: number): Promise<InvoiceEntity> {
    return this.transactionRunner.run(async (context) => {
      const pending = await this.requireInvoice(id, context);
      if (pending.status !== InvoiceStatus.PENDING) {
        throw new InvalidStateException({ message: 'Only a pending invoice can be approved', code: 'INVOICE_NOT_PENDING' });
      }
      const notes = readApprovalNotes(pending.isModified, input.notes);
      const approved = await this.invoiceRepository.markApproved({ id, notes }, context);
      const invoice = await this.requireInvoice(id, context);
      if (!approved) {
        throw new InvalidStateException({ message: 'Only a pending invoice can be approved', code: 'INVOICE_NOT_PENDING' });
      }
      await this.recordStatus(actorUserId, id, InvoiceStatus.PENDING, InvoiceStatus.APPROVED, context);
      const approvedCopy = invoiceApprovedCopy(id, notes);
      await this.notifyPharmacy(id, NotificationKind.INVOICE_APPROVED, approvedCopy.title, approvedCopy.body, context);
      return invoice;
    });
  }
  /**
   * Rejects one pending invoice and releases the quantity reserved at submission.
   */
  async rejectInvoice(id: number, input: RejectInvoiceInput, actorUserId: number): Promise<InvoiceEntity> {
    const rejectionReasonId = await this.readReasonId(input.rejectionReasonId);
    const customReason = readCustomReason(input.customReason);
    return this.transactionRunner.run(async (context) => {
      const pending = await this.requireInvoice(id, context);
      const rejected = await this.invoiceRepository.markRejected({ id, rejectionReasonId, customReason }, context);
      if (!rejected) {
        throw new InvalidStateException({ message: 'Only a pending invoice can be rejected', code: 'INVOICE_NOT_PENDING' });
      }
      await this.releaseItems(requireItems(pending), context);
      await this.recordStatus(actorUserId, id, InvoiceStatus.PENDING, InvoiceStatus.REJECTED, context);
      const rejectedCopy = invoiceRejectedCopy(id);
      await this.notifyPharmacy(id, NotificationKind.INVOICE_REJECTED, rejectedCopy.title, rejectedCopy.body, context);
      return this.requireInvoice(id, context);
    });
  }
  /**
   * Moves an approved invoice to assigned inside the caller's transaction.
   */
  async markAssigned(id: number, context: TransactionContext): Promise<void> {
    const assigned = await this.invoiceRepository.markAssigned(id, context);
    if (!assigned) {
      await this.requireInvoice(id, context);
      throw new InvalidStateException({ message: 'Only an approved invoice can be assigned', code: 'INVOICE_NOT_APPROVED' });
    }
  }
  /**
   * Moves an approved invoice of an assigned order to the recorded delivery result and returns its lines.
   */
  async markDelivered(id: number, status: InvoiceStatus, context: TransactionContext): Promise<InvoiceEntity> {
    const delivered = await this.invoiceRepository.markDelivered(id, status, context);
    const invoice = await this.requireInvoice(id, context);
    if (!delivered) {
      throw new InvalidStateException({ message: 'Only an assigned invoice can record a delivery result', code: 'INVOICE_NOT_ASSIGNED' });
    }
    return invoice;
  }
  /**
   * Loads an invoice inside an already open transaction.
   */
  async getInvoiceInTransaction(id: number, context: TransactionContext): Promise<InvoiceEntity> {
    return this.requireInvoice(id, context);
  }
  /**
   * Loads the pharmacy that owns the invoice.
   */
  async findPharmacyId(id: number, context?: TransactionContext): Promise<number> {
    const pharmacyId = await this.invoiceRepository.findPharmacyId(id, context);
    if (pharmacyId === null) {
      throw new ResourceNotFoundException('Invoice', id);
    }
    return pharmacyId;
  }
  /**
   * Loads an invoice only when it belongs to the signed-in pharmacy.
   */
  async getInvoiceForPharmacy(invoiceId: number, pharmacyId: number): Promise<InvoiceEntity> {
    const ownerId = await this.findPharmacyId(invoiceId);
    if (ownerId !== pharmacyId) {
      throw new ResourceNotFoundException('Invoice', invoiceId);
    }
    return this.getInvoiceById(invoiceId);
  }
  /**
   * Ranks this pharmacy's requested products by paid quantity.
   */
  async listMostRequested(pharmacyId: number, limit?: number, offset?: number): Promise<Page<RankedCatalogProduct>> {
    const page = normalizePage(limit, offset);
    const ranked = rankRequestedProducts(await this.invoiceRepository.listRequestedTotals(pharmacyId));
    const products = await this.productService.listProductsByIds(ranked.map((row) => row.productId));
    const present = keepExistingProducts(ranked, products).filter((row) => readPharmacyAvailableQuantity(row.product) > 0);
    return { items: present.slice(page.offset, page.offset + page.limit), total: present.length, limit: page.limit, offset: page.offset };
  }
  /**
   * Moves a missed or unpaid delivery to returned and returns the invoice.
   */
  async markReturned(id: number, context: TransactionContext): Promise<InvoiceEntity> {
    const returned = await this.invoiceRepository.markReturned(id, context);
    const invoice = await this.requireInvoice(id, context);
    if (!returned) {
      throw new InvalidStateException({ message: 'Only an unpaid or undelivered invoice can return to the warehouse', code: 'RETURN_NOT_ALLOWED' });
    }
    return invoice;
  }
  /**
   * Puts a missed or returned invoice back to approved. Stock is reserved by the caller when it was released.
   */
  async reopenForDelivery(id: number, context: TransactionContext): Promise<InvoiceEntity> {
    const reopened = await this.invoiceRepository.reopenForDelivery(id, context);
    const invoice = await this.requireInvoice(id, context);
    if (!reopened) {
      throw new InvalidStateException({ message: 'Only a missed or returned invoice can go out again', code: 'INVOICE_NOT_REOPENABLE' });
    }
    return invoice;
  }
  /**
   * Sends a returned invoice out for delivery again.
   */
  async markOutForDelivery(id: number, context: TransactionContext): Promise<InvoiceEntity> {
    const sent = await this.invoiceRepository.markOutForDelivery(id, context);
    const invoice = await this.requireInvoice(id, context);
    if (!sent) {
      throw new InvalidStateException({ message: 'Only an invoice in the warehouse can be sent out again', code: 'INVOICE_NOT_RETURNED' });
    }
    return invoice;
  }
  private async recordStatus(actorUserId: number, invoiceId: number, from: InvoiceStatus, to: InvoiceStatus, context: TransactionContext): Promise<void> {
    await this.auditService.record({
      actorUserId,
      action: AuditAction.INVOICE_STATUS_CHANGED,
      resourceType: 'invoice',
      resourceId: String(invoiceId),
      detail: { from, to },
    }, context);
  }
  private async notifyPharmacy(invoiceId: number, kind: NotificationKind, title: string, body: string, context: TransactionContext): Promise<void> {
    const pharmacyId = await this.findPharmacyId(invoiceId, context);
    await this.notificationService.notify({
      audience: NotificationAudience.PHARMACY,
      audienceId: pharmacyId,
      kind,
      title,
      body,
      resourceType: 'invoice',
      resourceId: invoiceId,
    }, context);
  }
  private async readReasonId(rejectionReasonId?: number): Promise<number | null> {
    if (rejectionReasonId === undefined) {
      return null;
    }
    const reason = await this.rejectionReasonService.requireActive(rejectionReasonId);
    return reason.id;
  }
  private async requireInvoice(id: number, context: TransactionContext): Promise<InvoiceEntity> {
    const invoice = await this.invoiceRepository.findById(id, context);
    if (!invoice) {
      throw new ResourceNotFoundException('Invoice', id);
    }
    return invoice;
  }
  private async requirePendingInvoice(id: number, context: TransactionContext): Promise<InvoiceEntity> {
    const invoice = await this.requireInvoice(id, context);
    if (invoice.status !== InvoiceStatus.PENDING) {
      throw new InvalidStateException({ message: 'Only a pending invoice can be changed', code: 'INVOICE_NOT_PENDING' });
    }
    return invoice;
  }
  private async requireModified(id: number, context: TransactionContext): Promise<void> {
    const modified = await this.invoiceRepository.markModified(id, context);
    if (!modified) {
      throw new InvalidStateException({ message: 'Only a pending invoice can be changed', code: 'INVOICE_NOT_PENDING' });
    }
  }
  private async reserveItems(items: readonly InvoiceItemEntity[], context: TransactionContext): Promise<void> {
    for (const item of items) {
      await this.productService.reserveRecordedStock({ productId: item.productId, warehouseId: item.primaryWarehouseId, quantity: item.totalQuantity }, context);
    }
  }
  private async releaseItems(items: readonly InvoiceItemEntity[], context: TransactionContext): Promise<void> {
    for (const item of items) {
      await this.productService.releaseRecordedStock({ productId: item.productId, warehouseId: item.primaryWarehouseId, quantity: item.totalQuantity }, context);
    }
  }
  private async adjustReservation(item: InvoiceItemEntity, nextTotalQuantity: number, context: TransactionContext): Promise<void> {
    const difference = nextTotalQuantity - item.totalQuantity;
    if (difference > 0) {
      await this.productService.reserveRecordedStock({ productId: item.productId, warehouseId: item.primaryWarehouseId, quantity: difference }, context);
      return;
    }
    if (difference < 0) {
      await this.productService.releaseRecordedStock({ productId: item.productId, warehouseId: item.primaryWarehouseId, quantity: -difference }, context);
    }
  }
}

function requireItems(invoice: InvoiceEntity): InvoiceItemEntity[] {
  if (!invoice.items) {
    throw new InvalidStateException({ message: 'The invoice lines were not loaded', code: 'INVOICE_LINES_MISSING' });
  }
  return invoice.items;
}

function requireItem(invoice: InvoiceEntity, itemId: number): InvoiceItemEntity {
  const item = requireItems(invoice).find((entry) => entry.id === itemId);
  if (!item) {
    throw new ResourceNotFoundException('Invoice item', itemId);
  }
  return item;
}

interface RankedCatalogProduct {
  readonly product: ProductEntity;
  readonly requestedQuantity: number;
}

function keepExistingProducts(ranked: readonly { readonly productId: number; readonly requestedQuantity: number }[], products: readonly ProductEntity[]): RankedCatalogProduct[] {
  const productsById = new Map(products.map((product) => [product.id, product]));
  return ranked.flatMap((row) => {
    const product = productsById.get(row.productId);
    return product ? [{ product, requestedQuantity: row.requestedQuantity }] : [];
  });
}

function readCustomReason(customReason?: string): string | null {
  if (customReason === undefined || customReason.length === 0) {
    return null;
  }
  return customReason;
}

function readApprovalNotes(isModified: boolean, notes?: string): string | null {
  const trimmed = notes?.trim() ?? '';
  if (!isModified) {
    return null;
  }
  if (trimmed.length === 0) {
    throw new InvalidStateException({ message: 'Notes are required when a modified invoice is approved', code: 'INVOICE_NOTES_REQUIRED' });
  }
  if (trimmed.length > INVOICE_NOTES_MAX_LENGTH) {
    throw new InvalidStateException({ message: 'The notes are longer than 500 characters', code: 'INVOICE_NOTES_TOO_LONG' });
  }
  return trimmed;
}
