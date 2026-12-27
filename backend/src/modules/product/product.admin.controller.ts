import { Body, Controller, Delete, Get, HttpCode, HttpStatus, Param, ParseIntPipe, Patch, Post, Put, Query, UploadedFile, UseGuards, UseInterceptors } from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { PageResponse } from '@/common/paging/page.response';
import { ApiBearerAuth, ApiBody, ApiConsumes, ApiOperation, ApiTags } from '@nestjs/swagger';
import { ValidationExceptions } from '@/common/exceptions/validation.exception';
import { PRODUCT_IMAGE_MAX_BYTES } from '@/modules/product/constants/product-image.constant';
import { LoggedInUser } from '@/common/decorators/requests/logged-in-user.decorator';
import { Roles } from '@/common/decorators/route/roles.decorator';
import { RolesGuard } from '@/common/guards/roles.guard';
import { Principal } from '@/common/auth/principal.interface';
import { ChangePrimaryWarehouseRequestDto } from '@/modules/product/dto/request/change-primary-warehouse-request.dto';
import { ListProductsByIdsRequestDto } from '@/modules/product/dto/request/list-products-by-ids-request.dto';
import { ListProductsQueryDto } from '@/modules/product/dto/request/list-products-query.dto';
import { CreateProductRequestDto } from '@/modules/product/dto/request/create-product-request.dto';
import { ReplaceProductStocksRequestDto } from '@/modules/product/dto/request/replace-product-stocks-request.dto';
import { UpdateProductRequestDto } from '@/modules/product/dto/request/update-product-request.dto';
import { UpdateProductStockQuantityRequestDto } from '@/modules/product/dto/request/update-product-stock-quantity-request.dto';
import { ProductResponse } from '@/modules/product/dto/response/model/product.response';
import { ProductService } from '@/modules/product/product.service';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { JwtAuthGuard } from '@/modules/user/guards/jwt-auth.guard';

/**
 * Products and stock managed from the admin dashboard.
 */
@ApiTags('Admin products')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(AccountRole.ADMIN)
@Controller('admin/products')
export class ProductAdminController {
  constructor(private readonly productService: ProductService) {}
  /**
   * Creates a product and links it to one or more warehouses.
   */
  @Post()
  @ApiOperation({ summary: 'Create a product' })
  async create(@Body() body: CreateProductRequestDto): Promise<ProductResponse> {
    const product = await this.productService.createProduct(body);
    return new ProductResponse(product);
  }
  /**
   * Searches products and returns one page.
   */
  @Get()
  @ApiOperation({ summary: 'Search products' })
  async list(@Query() query: ListProductsQueryDto): Promise<PageResponse<ProductResponse>> {
    const page = await this.productService.searchProducts(query);
    return new PageResponse(page.items.map((product) => new ProductResponse(product)), page.total, page.limit, page.offset);
  }
  /**
   * Loads the products on one order without paging through the catalog.
   */
  @Post('by-ids')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Read products by id' })
  async listByIds(@Body() body: ListProductsByIdsRequestDto): Promise<ProductResponse[]> {
    const products = await this.productService.listProductsByIds(body.ids);
    return products.map((product) => new ProductResponse(product));
  }
  /**
   * Reads one product and its warehouse quantities.
   */
  @Get(':id')
  @ApiOperation({ summary: 'Read a product' })
  async getProduct(@Param('id', ParseIntPipe) id: number): Promise<ProductResponse> {
    const product = await this.productService.getProductById(id);
    return new ProductResponse(product);
  }
  /**
   * Changes product data without changing warehouse quantities.
   */
  @Patch(':id')
  @ApiOperation({ summary: 'Update a product' })
  async update(@Param('id', ParseIntPipe) id: number, @Body() body: UpdateProductRequestDto): Promise<ProductResponse> {
    const product = await this.productService.updateProduct({ id, ...body });
    return new ProductResponse(product);
  }
  /**
   * Stores or replaces the product image in Amazon S3.
   */
  @Put(':id/image')
  @UseInterceptors(FileInterceptor('image', { limits: { fileSize: PRODUCT_IMAGE_MAX_BYTES } }))
  @ApiConsumes('multipart/form-data')
  @ApiBody({ schema: { type: 'object', required: ['image'], properties: { image: { type: 'string', format: 'binary' } } } })
  @ApiOperation({ summary: 'Upload a product image' })
  async replaceImage(@Param('id', ParseIntPipe) id: number, @UploadedFile() file?: Express.Multer.File): Promise<ProductResponse> {
    if (!file) {
      throw new ValidationExceptions({
        message: 'Invalid input',
        validationErrorObjects: [{ field: 'image', messages: ['Choose a JPEG, PNG, or WebP image.'] }],
      });
    }
    const product = await this.productService.replaceProductImage(id, { buffer: file.buffer, size: file.size });
    return new ProductResponse(product);
  }
  /**
   * Removes the product image from storage and clears the stored URL.
   */
  @Delete(':id/image')
  @ApiOperation({ summary: 'Delete a product image' })
  async removeImage(@Param('id', ParseIntPipe) id: number): Promise<ProductResponse> {
    const product = await this.productService.deleteProductImage(id);
    return new ProductResponse(product);
  }
  /**
   * Replaces the warehouses linked to a product and their quantities.
   */
  @Put(':id/stocks')
  @ApiOperation({ summary: 'Replace product warehouse quantities' })
  async replaceStocks(@LoggedInUser() currentUser: Principal, @Param('id', ParseIntPipe) id: number, @Body() body: ReplaceProductStocksRequestDto): Promise<ProductResponse> {
    const product = await this.productService.replaceStocks(id, body.stocks, currentUser.id);
    return new ProductResponse(product);
  }
  /**
   * Changes the quantity in one warehouse.
   */
  @Patch(':id/stocks/:warehouseId')
  @ApiOperation({ summary: 'Update one warehouse quantity' })
  async updateQuantity(
    @LoggedInUser() currentUser: Principal,
    @Param('id', ParseIntPipe) id: number,
    @Param('warehouseId', ParseIntPipe) warehouseId: number,
    @Body() body: UpdateProductStockQuantityRequestDto,
  ): Promise<ProductResponse> {
    const product = await this.productService.updateStockQuantity(id, warehouseId, body.quantity, currentUser.id);
    return new ProductResponse(product);
  }
  /**
   * Chooses the only primary warehouse among the linked warehouses.
   */
  @Patch(':id/primary-warehouse')
  @ApiOperation({ summary: 'Change the primary warehouse' })
  async changePrimary(@Param('id', ParseIntPipe) id: number, @Body() body: ChangePrimaryWarehouseRequestDto): Promise<ProductResponse> {
    const product = await this.productService.changePrimaryWarehouse(id, body.warehouseId);
    return new ProductResponse(product);
  }
  /**
   * Deletes a product that has never appeared on an invoice.
   */
  @Delete(':id')
  @HttpCode(HttpStatus.NO_CONTENT)
  @ApiOperation({ summary: 'Delete a product' })
  async remove(@Param('id', ParseIntPipe) id: number): Promise<void> {
    await this.productService.deleteProduct(id);
  }
}
