import { Module } from '@nestjs/common';
import { DatabaseProviderModule } from '@/providers/database/database-provider.module';
import { AreaService } from '@/modules/location/area.service';
import { GovernorateService } from '@/modules/location/governorate.service';
import { AreaPrismaRepository } from '@/modules/location/repository/area-prisma.repository';
import { AreaRepository } from '@/modules/location/repository/area.repository';
import { GovernoratePrismaRepository } from '@/modules/location/repository/governorate-prisma.repository';
import { GovernorateRepository } from '@/modules/location/repository/governorate.repository';

/**
 * Governorates and the districts nested under them.
 */
@Module({
  imports: [DatabaseProviderModule],
  providers: [
    GovernorateService,
    AreaService,
    { provide: GovernorateRepository, useClass: GovernoratePrismaRepository },
    { provide: AreaRepository, useClass: AreaPrismaRepository },
  ],
  exports: [GovernorateService, AreaService],
})
export class LocationModule {}
