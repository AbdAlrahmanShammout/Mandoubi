import { Injectable } from '@nestjs/common';
import { TransactionContext } from '@/common/base/transaction-context';
import { ResourceNotFoundException } from '@/common/exceptions/resource-not-found.exception';
import { Page } from '@/common/paging/page';
import { NotificationEntity } from '@/modules/notification/entity/notification.entity';
import { NotificationAudience } from '@/modules/notification/enum/notification-audience.enum';
import { NotificationKind } from '@/modules/notification/enum/notification-kind.enum';
import { NotificationRepository, NotificationSearchRepoInput } from '@/modules/notification/repository/notification.repository';

/**
 * In-app message created with a business event.
 */
export interface NotifyInput {
  readonly audience: NotificationAudience;
  readonly audienceId: number | null;
  readonly kind: NotificationKind;
  readonly title: string;
  readonly body: string;
  readonly resourceType: string;
  readonly resourceId: number;
}

/**
 * Stores and reads in-app notifications. It does not send push messages.
 */
@Injectable()
export class NotificationService {
  constructor(private readonly notificationRepository: NotificationRepository) {}
  /**
   * Stores one notification. Pass the open transaction so it commits with the event.
   */
  async notify(input: NotifyInput, context?: TransactionContext): Promise<void> {
    await this.notificationRepository.create(input, context);
  }
  /**
   * Returns one inbox page, newest first.
   */
  async search(input: NotificationSearchRepoInput): Promise<Page<NotificationEntity>> {
    return this.notificationRepository.search(input);
  }
  /**
   * Counts unread rows for one inbox.
   */
  async countUnread(audience: NotificationAudience, audienceId: number | null): Promise<number> {
    return this.notificationRepository.countUnread(audience, audienceId);
  }
  /**
   * Marks one notification read for its owner.
   */
  async markRead(id: number, audience: NotificationAudience, audienceId: number | null): Promise<NotificationEntity> {
    const marked = await this.notificationRepository.markRead(id, audience, audienceId);
    if (!marked) {
      throw new ResourceNotFoundException('Notification', id);
    }
    const notification = await this.notificationRepository.findOne(id, audience, audienceId);
    if (!notification) {
      throw new ResourceNotFoundException('Notification', id);
    }
    return notification;
  }
  /**
   * Marks every unread row in the inbox.
   */
  async markAllRead(audience: NotificationAudience, audienceId: number | null): Promise<number> {
    return this.notificationRepository.markAllRead(audience, audienceId);
  }
}
