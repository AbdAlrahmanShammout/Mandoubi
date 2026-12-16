import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { TransactionContext } from '@/common/base/transaction-context';
import { Page, normalizePage } from '@/common/paging/page';
import { readSortDirection } from '@/common/paging/read-sort-direction';
import { resolvePrismaClient } from '@/providers/database/prisma/prisma-client.resolver';
import { PrismaProviderService } from '@/providers/database/prisma/prisma-provider.service';
import { NotificationEntity } from '@/modules/notification/entity/notification.entity';
import { NotificationAudience } from '@/modules/notification/enum/notification-audience.enum';
import { NotificationKind } from '@/modules/notification/enum/notification-kind.enum';
import { NotificationReadFilter } from '@/modules/notification/enum/notification-read-filter.enum';
import { CreateNotificationRepoInput, NotificationRepository, NotificationSearchRepoInput } from '@/modules/notification/repository/notification.repository';

/**
 * Prisma storage for in-app notifications.
 */
@Injectable()
export class NotificationPrismaRepository extends NotificationRepository {
  constructor(private readonly prisma: PrismaProviderService) {
    super();
  }
  /** Inserts one notification on the given transaction when one is open. */
  async create(input: CreateNotificationRepoInput, context?: TransactionContext): Promise<void> {
    const client = resolvePrismaClient(this.prisma, context);
    await client.notification.create({ data: input });
  }
  /** Returns one inbox page, newest first. */
  async search(input: NotificationSearchRepoInput): Promise<Page<NotificationEntity>> {
    const page = normalizePage(input.limit, input.offset);
    const where = inboxWhere(input);
    const [total, results] = await Promise.all([
      this.prisma.notification.count({ where }),
      this.prisma.notification.findMany({ where, orderBy: notificationOrderBy(input), skip: page.offset, take: page.limit }),
    ]);
    return { items: results.map((result) => toEntity(result)), total, limit: page.limit, offset: page.offset };
  }
  /** Counts rows that have not been read. */
  async countUnread(audience: NotificationAudience, audienceId: number | null): Promise<number> {
    return this.prisma.notification.count({ where: { audience, audienceId, readAt: null } });
  }
  /** Loads one owned notification. */
  async findOne(id: number, audience: NotificationAudience, audienceId: number | null): Promise<NotificationEntity | null> {
    const result = await this.prisma.notification.findFirst({ where: { id, audience, audienceId } });
    return result ? toEntity(result) : null;
  }
  /** Marks one owned unread notification. */
  async markRead(id: number, audience: NotificationAudience, audienceId: number | null): Promise<boolean> {
    const updated = await this.prisma.notification.updateMany({ where: { id, audience, audienceId, readAt: null }, data: { readAt: new Date() } });
    return updated.count === 1;
  }
  /** Marks every unread row in the inbox. */
  async markAllRead(audience: NotificationAudience, audienceId: number | null): Promise<number> {
    const updated = await this.prisma.notification.updateMany({ where: { audience, audienceId, readAt: null }, data: { readAt: new Date() } });
    return updated.count;
  }
}

function notificationOrderBy(input: NotificationSearchRepoInput): Prisma.NotificationOrderByWithRelationInput[] {
  const direction = input.sortBy ? readSortDirection(input.sortDirection, 'asc') : 'desc';
  if (input.sortBy === 'title') {
    return [{ title: direction }, { id: 'desc' }];
  }
  if (input.sortBy === 'kind') {
    return [{ kind: direction }, { id: 'desc' }];
  }
  if (input.sortBy === 'createdAt') {
    return [{ createdAt: direction }, { id: 'desc' }];
  }
  if (input.sortBy === 'read') {
    return [{ readAt: { sort: direction, nulls: direction === 'asc' ? 'first' : 'last' } }, { id: 'desc' }];
  }
  return [{ id: 'desc' }];
}

function inboxWhere(input: NotificationSearchRepoInput): Prisma.NotificationWhereInput {
  return {
    audience: input.audience,
    audienceId: input.audienceId,
    ...(input.kind ? { kind: input.kind } : {}),
    ...(input.read === NotificationReadFilter.UNREAD ? { readAt: null } : {}),
    ...(input.read === NotificationReadFilter.READ ? { readAt: { not: null } } : {}),
  };
}

function toEntity(result: { id: number; audience: string; audienceId: number | null; kind: string; title: string; body: string; resourceType: string; resourceId: number; readAt: Date | null; createdAt: Date }): NotificationEntity {
  const notification = new NotificationEntity();
  notification.id = result.id;
  notification.audience = result.audience as NotificationAudience;
  notification.audienceId = result.audienceId;
  notification.kind = result.kind as NotificationKind;
  notification.title = result.title;
  notification.body = result.body;
  notification.resourceType = result.resourceType;
  notification.resourceId = result.resourceId;
  notification.readAt = result.readAt;
  notification.createdAt = result.createdAt;
  return notification;
}
