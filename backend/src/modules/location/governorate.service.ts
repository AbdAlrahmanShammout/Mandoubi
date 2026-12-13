import { Injectable } from '@nestjs/common';
import { InvalidStateException } from '@/common/exceptions/invalid-state.exception';
import { ResourceNotFoundException } from '@/common/exceptions/resource-not-found.exception';
import { GovernorateEntity } from '@/modules/location/entity/governorate.entity';
import { AreaRepository } from '@/modules/location/repository/area.repository';
import { GovernorateRepository } from '@/modules/location/repository/governorate.repository';

/**
 * Syrian governorates selected on a pharmacy address.
 */
@Injectable()
export class GovernorateService {
  constructor(
    private readonly governorateRepository: GovernorateRepository,
    private readonly areaRepository: AreaRepository,
  ) {}
  /**
   * Opens a governorate.
   */
  async createGovernorate(name: string): Promise<GovernorateEntity> {
    return this.governorateRepository.create(name);
  }
  /**
   * Loads one governorate or fails when it does not exist.
   */
  async getGovernorateById(id: number): Promise<GovernorateEntity> {
    const governorate = await this.governorateRepository.findById(id);
    if (!governorate) {
      throw new ResourceNotFoundException('Governorate', id);
    }
    return governorate;
  }
  /**
   * Lists every governorate.
   */
  async listGovernorates(): Promise<GovernorateEntity[]> {
    return this.governorateRepository.list();
  }
  /**
   * Renames a governorate.
   */
  async renameGovernorate(input: { readonly id: number; readonly name: string }): Promise<GovernorateEntity> {
    const governorate = await this.governorateRepository.rename(input);
    if (!governorate) {
      throw new ResourceNotFoundException('Governorate', input.id);
    }
    return governorate;
  }
  /**
   * Deletes a governorate. A used governorate must name another governorate and one of its areas.
   */
  async deleteGovernorate(input: { readonly id: number; readonly replacementGovernorateId?: number; readonly replacementAreaId?: number }): Promise<void> {
    const governorate = await this.getGovernorateById(input.id);
    const pharmacyCount = await this.governorateRepository.countPharmacies(governorate.id);
    if (pharmacyCount === 0) {
      await this.governorateRepository.deleteWithAreas(governorate.id);
      return;
    }
    const replacement = await this.requireReplacement(governorate.id, input.replacementGovernorateId, input.replacementAreaId);
    await this.governorateRepository.replaceAndDelete({
      id: governorate.id,
      replacementGovernorateId: replacement.governorateId,
      replacementAreaId: replacement.areaId,
    });
  }
  private async requireReplacement(
    governorateId: number,
    replacementGovernorateId?: number,
    replacementAreaId?: number,
  ): Promise<{ readonly governorateId: number; readonly areaId: number }> {
    if (replacementGovernorateId === undefined || replacementAreaId === undefined) {
      throw new InvalidStateException({
        message: 'Choose another governorate and one of its areas before deleting a governorate that pharmacies use',
        code: 'REPLACEMENT_REQUIRED',
      });
    }
    if (replacementGovernorateId === governorateId) {
      throw new InvalidStateException({
        message: 'The replacement governorate must be a different governorate',
        code: 'REPLACEMENT_UNCHANGED',
      });
    }
    const governorate = await this.getGovernorateById(replacementGovernorateId);
    const area = await this.areaRepository.findById(replacementAreaId);
    if (!area || area.governorateId !== governorate.id) {
      throw new InvalidStateException({
        message: 'The replacement area must belong to the replacement governorate',
        code: 'AREA_GOVERNORATE_MISMATCH',
      });
    }
    return { governorateId: governorate.id, areaId: area.id };
  }
}
