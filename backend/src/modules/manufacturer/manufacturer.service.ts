import { Injectable } from '@nestjs/common';
import { InvalidStateException } from '@/common/exceptions/invalid-state.exception';
import { ResourceNotFoundException } from '@/common/exceptions/resource-not-found.exception';
import { Page, normalizePage } from '@/common/paging/page';
import { UpdateManufacturerRepoInput, UpdateManufacturerStatusRepoInput } from '@/modules/manufacturer/defs/manufacturer-repository.defs';
import { ManufacturerEntity } from '@/modules/manufacturer/entity/manufacturer.entity';
import { ManufacturerStatus } from '@/modules/manufacturer/enum/manufacturer-status.enum';
import { ManufacturerRepository, ManufacturerSearchInput } from '@/modules/manufacturer/repository/manufacturer.repository';

/**
 * Manufacturer records selected when a product is created.
 */
@Injectable()
export class ManufacturerService {
  constructor(private readonly manufacturerRepository: ManufacturerRepository) {}
  /**
   * Opens an active manufacturer.
   */
  async createManufacturer(name: string): Promise<ManufacturerEntity> {
    return this.manufacturerRepository.create({ name, status: ManufacturerStatus.ACTIVE });
  }
  /**
   * Loads one manufacturer or fails when it does not exist.
   */
  async getManufacturerById(id: number): Promise<ManufacturerEntity> {
    const manufacturer = await this.manufacturerRepository.findById(id);
    if (!manufacturer) {
      throw new ResourceNotFoundException('Manufacturer', id);
    }
    return manufacturer;
  }
  /**
   * Lists manufacturers that have not been removed.
   */
  async listManufacturers(): Promise<ManufacturerEntity[]> {
    return this.manufacturerRepository.list();
  }
  /**
   * Searches manufacturers on the server and returns one page plus the match count.
   */
  async searchManufacturers(input: Omit<ManufacturerSearchInput, 'limit' | 'offset'> & { readonly limit?: number; readonly offset?: number }): Promise<Page<ManufacturerEntity>> {
    const page = normalizePage(input.limit, input.offset);
    const result = await this.manufacturerRepository.search({ ...input, ...page });
    return { ...result, ...page };
  }
  /**
   * Changes the manufacturer name.
   */
  async updateManufacturer(input: UpdateManufacturerRepoInput): Promise<ManufacturerEntity> {
    const manufacturer = await this.manufacturerRepository.update(input);
    if (!manufacturer) {
      throw new ResourceNotFoundException('Manufacturer', input.id);
    }
    return manufacturer;
  }
  /**
   * Activates or deactivates a manufacturer.
   */
  async updateStatus(input: UpdateManufacturerStatusRepoInput): Promise<ManufacturerEntity> {
    const manufacturer = await this.manufacturerRepository.updateStatus(input);
    if (!manufacturer) {
      throw new ResourceNotFoundException('Manufacturer', input.id);
    }
    return manufacturer;
  }
  /**
   * Deletes a manufacturer that has no products.
   */
  async deleteManufacturer(id: number): Promise<void> {
    await this.getManufacturerById(id);
    const productCount = await this.manufacturerRepository.countLinkedProducts(id);
    if (productCount > 0) {
      throw new InvalidStateException({ message: 'This manufacturer has products and cannot be deleted', code: 'MANUFACTURER_HAS_PRODUCTS' });
    }
    const deleted = await this.manufacturerRepository.delete(id);
    if (!deleted) {
      throw new ResourceNotFoundException('Manufacturer', id);
    }
  }
}
