import { ApiProperty } from '@nestjs/swagger';

/**
 * How many unread rows were marked read in one request.
 */
export class NotificationReadResultResponse {
  @ApiProperty({ example: 3 })
  readonly updated: number;
  constructor(updated: number) {
    this.updated = updated;
  }
}
