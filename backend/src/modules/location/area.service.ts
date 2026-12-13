import { Injectable } from '@nestjs/common';
import { ResourceNotFoundException } from '@/common/exceptions/resource-not-found.exception';
import { InvalidStateException } from '@/common/exceptions/invalid-state.exception';
import { AreaEntity } from '@/modules/location/entity/area.entity';
import { AreaRepository } from '@/modules/location/repository/area.repository';
import { GovernorateRepository } from '@/modules/location/repository/governorate.repository';

/**
 * Districts nested under a governorate.
 */
@Injectable()
export class AreaService {
  constructor(
    private readonly areaRepository: AreaRepository,
    private readonly governorateRepository: GovernorateRepository,
  ) {}
  /**
   * Opens a district under an existing governorate.
   */
  async createArea(input: { readonly governorateId: number; readonly name: string }): Promise<AreaEntity> {
    await this.requireGovernorate(input.governorateId);
    return this.areaRepository.create(input);
  }
  /**
   * Loads one district or fails when it does not exist.
   */
  async getAreaById(id: number): Promise<AreaEntity> {
    const area = await this.areaRepository.findById(id);
    if (!area) {
      throw new ResourceNotFoundException('Area', id);
    }
    return area;
  }
  /**
   * Lists districts. A governorate id limits the list to that governorate.
   */
  async listAreas(governorateId?: number): Promise<AreaEntity[]> {
    if (governorateId !== undefined) {
      await this.requireGovernorate(governorateId);
    }
    return this.areaRepository.list(governorateId);
  }
  /**
   * Renames a district.
   */
  async renameArea(input: { readonly id: number; readonly name: string }): Promise<AreaEntity> {
    const area = await this.areaRepository.rename(input);
    if (!area) {
      throw new ResourceNotFoundException('Area', input.id);
    }
    return area;
  }
  /**
   * Deletes a district. A used district must name another district to receive its pharmacies.
   */
  async deleteArea(input: { readonly id: number; readonly replacementAreaId?: number }): Promise<void> {
    const area = await this.getAreaById(input.id);
    const pharmacyCount = await this.areaRepository.countPharmacies(area.id);
    if (pharmacyCount === 0) {
      await this.areaRepository.delete(area.id);
      return;
    }
    const replacement = await this.requireReplacement(area.id, input.replacementAreaId);
    await this.areaRepository.replaceAndDelete({
      id: area.id,
      replacementAreaId: replacement.id,
      replacementGovernorateId: replacement.governorateId,
    });
  }
  private async requireGovernorate(id: number): Promise<void> {
    const governorate = await this.governorateRepository.findById(id);
    if (!governorate) {
      throw new ResourceNotFoundException('Governorate', id);
    }
  }
  private async requireReplacement(areaId: number, replacementAreaId?: number): Promise<AreaEntity> {
    if (replacementAreaId === undefined) {
      throw new InvalidStateException({
        message: 'Choose another area before deleting one that pharmacies use',
        code: 'REPLACEMENT_REQUIRED',
      });
    }
    if (replacementAreaId === areaId) {
      throw new InvalidStateException({
        message: 'The replacement area must be a different area',
        code: 'REPLACEMENT_UNCHANGED',
      });
    }
    return this.getAreaById(replacementAreaId);
  }
}
