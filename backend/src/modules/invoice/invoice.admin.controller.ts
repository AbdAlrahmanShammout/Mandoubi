import { Body, Controller, Delete, Get, HttpCode, HttpStatus, Param, ParseIntPipe, Patch, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { LoggedInUser } from '@/common/decorators/requests/logged-in-user.decorator';
import { Roles } from '@/common/decorators/route/roles.decorator';
import { RolesGuard } from '@/common/guards/roles.guard';
import { Principal } from '@/common/auth/principal.interface';
import { ApproveInvoiceRequestDto } from '@/modules/invoice/dto/request/approve-invoice-request.dto';
import { RejectInvoiceRequestDto } from '@/modules/invoice/dto/request/reject-invoice-request.dto';
import { UpdateInvoiceItemRequestDto } from '@/modules/invoice/dto/request/update-invoice-item-request.dto';
import { InvoiceResponse } from '@/modules/invoice/dto/response/model/invoice.response';
import { InvoiceService } from '@/modules/invoice/invoice.service';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { JwtAuthGuard } from '@/modules/user/guards/jwt-auth.guard';

/**
 * Invoice review for the admin dashboard. Approval is a separate action.
 */
@ApiTags('Admin invoices')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(AccountRole.ADMIN)
@Controller('admin/invoices')
export class InvoiceAdminController {
  constructor(private readonly invoiceService: InvoiceService) {}
  /**
   * Opens one invoice and the prices captured when it was submitted.
   */
  @Get(':id')
  @ApiOperation({ summary: 'Read an invoice for review' })
  async getInvoice(@Param('id', ParseIntPipe) id: number): Promise<InvoiceResponse> {
    const invoice = await this.invoiceService.getInvoiceById(id);
    return new InvoiceResponse(invoice);
  }
  /**
   * Changes the paid quantity on one pending invoice line.
   */
  @Patch(':id/items/:itemId')
  @ApiOperation({ summary: 'Change a pending invoice line quantity' })
  async updateItem(@Param('id', ParseIntPipe) id: number, @Param('itemId', ParseIntPipe) itemId: number, @Body() body: UpdateInvoiceItemRequestDto): Promise<InvoiceResponse> {
    const invoice = await this.invoiceService.updateInvoiceItem({ invoiceId: id, itemId, paidQuantity: body.paidQuantity });
    return new InvoiceResponse(invoice);
  }
  /**
   * Removes one line from a pending invoice.
   */
  @Delete(':id/items/:itemId')
  @ApiOperation({ summary: 'Remove a pending invoice line' })
  async removeItem(@Param('id', ParseIntPipe) id: number, @Param('itemId', ParseIntPipe) itemId: number): Promise<InvoiceResponse> {
    const invoice = await this.invoiceService.removeInvoiceItem(id, itemId);
    return new InvoiceResponse(invoice);
  }
  /**
   * Approves one invoice. Quantity was reserved when the pharmacy submitted the order.
   */
  @Post(':id/approve')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Approve an invoice' })
  async approve(@LoggedInUser() currentUser: Principal, @Param('id', ParseIntPipe) id: number, @Body() body: ApproveInvoiceRequestDto): Promise<InvoiceResponse> {
    const invoice = await this.invoiceService.approveInvoice(id, body ?? {}, currentUser.id);
    return new InvoiceResponse(invoice);
  }
  /**
   * Rejects one pending invoice and releases the quantity reserved at submission.
   */
  @Post(':id/reject')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Reject an invoice' })
  async reject(@LoggedInUser() currentUser: Principal, @Param('id', ParseIntPipe) id: number, @Body() body: RejectInvoiceRequestDto): Promise<InvoiceResponse> {
    const invoice = await this.invoiceService.rejectInvoice(id, body, currentUser.id);
    return new InvoiceResponse(invoice);
  }
}
