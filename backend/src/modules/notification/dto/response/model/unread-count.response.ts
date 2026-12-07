import { ApiProperty } from '@nestjs/swagger';

/**
 * How many inbox rows still have no read time.
 */
export class UnreadCountResponse {
  @ApiProperty({ example: 2 })
  readonly count: number;
  constructor(count: number) {
    this.count = count;
  }
}
