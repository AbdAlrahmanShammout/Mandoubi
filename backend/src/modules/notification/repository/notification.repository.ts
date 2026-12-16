import { TransactionContext } from '@/common/base/transaction-context';
import { Page } from '@/common/paging/page';
import { NotificationEntity } from '@/modules/notification/entity/notification.entity';
import { NotificationAudience } from '@/modules/notification/enum/notification-audience.enum';
import { NotificationKind } from '@/modules/notification/enum/notification-kind.enum';
import { NotificationReadFilter } from '@/modules/notification/enum/notification-read-filter.enum';

/**
 * In-app message written with the event that caused it.
 */
export interface CreateNotificationRepoInput {
  readonly audience: NotificationAudience;
  readonly audienceId: number | null;
  readonly kind: NotificationKind;
  readonly title: string;
  readonly body: string;
  readonly resourceType: string;
  readonly resourceId: number;
}

/**
 * Inbox filters applied before paging.
 */
export interface NotificationSearchRepoInput {
  readonly audience: NotificationAudience;
  readonly audienceId: number | null;
  readonly kind?: NotificationKind;
  readonly read?: NotificationReadFilter;
  readonly sortBy?: 'title' | 'kind' | 'createdAt' | 'read';
  readonly sortDirection?: 'asc' | 'desc';
  readonly limit?: number;
  readonly offset?: number;
}

/**
 * Persistence contract for in-app notifications.
 */
export abstract class NotificationRepository {
  /** Inserts one notification. */
  abstract create(input: CreateNotificationRepoInput, context?: TransactionContext): Promise<void>;
  /** Returns one inbox page, newest first. */
  abstract search(input: NotificationSearchRepoInput): Promise<Page<NotificationEntity>>;
  /** Counts rows that have not been read. */
  abstract countUnread(audience: NotificationAudience, audienceId: number | null): Promise<number>;
  /** Loads one owned notification. */
  abstract findOne(id: number, audience: NotificationAudience, audienceId: number | null): Promise<NotificationEntity | null>;
  /** Marks one notification read when it belongs to the audience and is still unread. */
  abstract markRead(id: number, audience: NotificationAudience, audienceId: number | null): Promise<boolean>;
  /** Marks every unread row in the inbox. Returns how many changed. */
  abstract markAllRead(audience: NotificationAudience, audienceId: number | null): Promise<number>;
}
