import { describe, expect, it } from '@jest/globals';
import { orderMeetsMinimum } from '@/modules/order/helpers/order-meets-minimum.helper';

describe('order meets minimum', () => {
  it('accepts an order when either currency total is above its floor', () => {
    expect(orderMeetsMinimum({ sypTotal: '150000.00', usdTotal: '0.00', minimumSyp: '100000.00', minimumUsd: '10.00' })).toBe(true);
    expect(orderMeetsMinimum({ sypTotal: '1000.00', usdTotal: '15.00', minimumSyp: '100000.00', minimumUsd: '10.00' })).toBe(true);
  });
  it('rejects an order that only meets a floor exactly or stays under both', () => {
    expect(orderMeetsMinimum({ sypTotal: '100000.00', usdTotal: '10.00', minimumSyp: '100000.00', minimumUsd: '10.00' })).toBe(false);
    expect(orderMeetsMinimum({ sypTotal: '50000.00', usdTotal: '5.00', minimumSyp: '100000.00', minimumUsd: '10.00' })).toBe(false);
  });
  it('treats a zero floor as any positive amount in that currency', () => {
    expect(orderMeetsMinimum({ sypTotal: '1.00', usdTotal: '0.00', minimumSyp: '0.00', minimumUsd: '0.00' })).toBe(true);
    expect(orderMeetsMinimum({ sypTotal: '0.00', usdTotal: '0.00', minimumSyp: '0.00', minimumUsd: '0.00' })).toBe(false);
  });
});
