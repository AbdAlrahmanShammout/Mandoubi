import { afterAll, beforeAll, describe, expect, it } from '@jest/globals';
import { NestFactory } from '@nestjs/core';
import { NestExpressApplication } from '@nestjs/platform-express';
import { AddressInfo } from 'net';
import { configureApp } from '@/main';
import { AppModule } from '@/app.module';
import { ProductCategory } from '@/modules/product/enum/product-category.enum';
import { loadPharmacyPlace, pharmacyAccountBody } from './support/pharmacy-account';

describe('Invoice review edits and approval notes', () => {
  let app: NestExpressApplication;
  let baseUrl = '';
  let adminToken = '';
  let pharmacyToken = '';
  let firstProductId = 0;
  let secondProductId = 0;
  let warehouseId = 0;
  const suffix = `${Date.now()}${Math.floor(Math.random() * 1000)}`.slice(-8);
  beforeAll(async () => {
    app = await NestFactory.create<NestExpressApplication>(AppModule, { bodyParser: false });
    await configureApp(app);
    await app.listen(0);
    const address = app.getHttpServer().address() as AddressInfo;
    baseUrl = `http://127.0.0.1:${address.port}`;
    const admin = await request(baseUrl, '/admin/auth/sign-in', {
      method: 'POST',
      body: { mobileNumber: process.env.ADMIN_MOBILE, password: process.env.ADMIN_PASSWORD },
    });
    adminToken = readString(admin.body, 'accessToken');
    const warehouse = await request(baseUrl, '/admin/warehouses', {
      method: 'POST',
      token: adminToken,
      body: { name: `Review Warehouse ${suffix}`, address: 'Industrial Zone' },
    });
    warehouseId = readNumber(warehouse.body, 'id');
    const manufacturer = await request(baseUrl, '/admin/manufacturers', {
      method: 'POST',
      token: adminToken,
      body: { name: `Review Maker ${suffix}` },
    });
    const manufacturerId = readNumber(manufacturer.body, 'id');
    const first = await request(baseUrl, '/admin/products', {
      method: 'POST',
      token: adminToken,
      body: productBody(manufacturerId, warehouseId, `REVA${suffix}`, true),
    });
    const second = await request(baseUrl, '/admin/products', {
      method: 'POST',
      token: adminToken,
      body: productBody(manufacturerId, warehouseId, `REVB${suffix}`, false),
    });
    firstProductId = readNumber(first.body, 'id');
    secondProductId = readNumber(second.body, 'id');
    const place = await loadPharmacyPlace(baseUrl, adminToken);
    const pharmacy = await request(baseUrl, '/admin/pharmacies', {
      method: 'POST',
      token: adminToken,
      body: pharmacyAccountBody({
        name: `Review Pharmacy ${suffix}`,
        mobileNumber: `09${suffix}`,
        password: 'pharmacy-password',
        place,
        addressDetail: 'Baghdad Street',
      }),
    });
    expect(pharmacy.status).toBe(201);
    const session = await request(baseUrl, '/pharmacy/auth/sign-in', {
      method: 'POST',
      body: { mobileNumber: `09${suffix}`, password: 'pharmacy-password' },
    });
    pharmacyToken = readString(session.body, 'accessToken');
  });
  afterAll(async () => {
    await app.close();
  });
  it('lets review change quantity, remove a line, and requires notes only after a change', async () => {
    const submitted = await request(baseUrl, '/pharmacy/orders', {
      method: 'POST',
      token: pharmacyToken,
      body: {
        items: [
          { productId: firstProductId, paidQuantity: 8 },
          { productId: secondProductId, paidQuantity: 2 },
        ],
      },
    });
    expect(submitted.status).toBe(201);
    const invoice = readArray(submitted.body, 'invoices')[0];
    const invoiceId = readNumber(invoice, 'id');
    const items = readArray(invoice, 'items');
    const offered = items.find((item) => readNumber(item, 'productId') === firstProductId);
    const plain = items.find((item) => readNumber(item, 'productId') === secondProductId);
    if (!offered || !plain) {
      throw new Error('The submitted invoice lines were missing');
    }
    expect(invoice.isModified).toBe(false);
    expect(readNullable(invoice, 'notes')).toBeNull();
    expect(await readReserved(firstProductId)).toBe(10);
    expect(await readReserved(secondProductId)).toBe(2);
    const changed = await request(baseUrl, `/admin/invoices/${invoiceId}/items/${readNumber(offered, 'id')}`, {
      method: 'PATCH',
      token: adminToken,
      body: { paidQuantity: 4 },
    });
    expect(changed.status).toBe(200);
    expect(changed.body && isRecord(changed.body) ? changed.body.isModified : null).toBe(true);
    const changedItem = readArray(changed.body, 'items').find((item) => readNumber(item, 'productId') === firstProductId);
    if (!changedItem) {
      throw new Error('The changed line was missing');
    }
    expect(readNumber(changedItem, 'paidQuantity')).toBe(4);
    expect(readNumber(changedItem, 'freeQuantity')).toBe(1);
    expect(readNumber(changedItem, 'totalQuantity')).toBe(5);
    expect(readString(changedItem, 'lineAmount')).toBe('60000.00');
    expect(await readReserved(firstProductId)).toBe(5);
    const removed = await request(baseUrl, `/admin/invoices/${invoiceId}/items/${readNumber(plain, 'id')}`, {
      method: 'DELETE',
      token: adminToken,
    });
    expect(removed.status).toBe(200);
    expect(readArray(removed.body, 'items')).toHaveLength(1);
    expect(await readReserved(secondProductId)).toBe(0);
    const lastItem = await request(baseUrl, `/admin/invoices/${invoiceId}/items/${readNumber(changedItem, 'id')}`, {
      method: 'DELETE',
      token: adminToken,
    });
    expect(lastItem.status).toBe(400);
    expect(readString(lastItem.body, 'code')).toBe('INVOICE_LAST_ITEM');
    const missingNotes = await request(baseUrl, `/admin/invoices/${invoiceId}/approve`, { method: 'POST', token: adminToken, body: {} });
    expect(missingNotes.status).toBe(400);
    expect(readString(missingNotes.body, 'code')).toBe('INVOICE_NOTES_REQUIRED');
    const approved = await request(baseUrl, `/admin/invoices/${invoiceId}/approve`, {
      method: 'POST',
      token: adminToken,
      body: { notes: 'الكمية المتاحة أقل من المطلوب' },
    });
    expect(approved.status).toBe(200);
    expect(readString(approved.body, 'status')).toBe('APPROVED');
    expect(readString(approved.body, 'notes')).toBe('الكمية المتاحة أقل من المطلوب');
    expect(await readReserved(firstProductId)).toBe(5);
    const pharmacyInvoice = await request(baseUrl, `/pharmacy/invoices/${invoiceId}`, { token: pharmacyToken });
    expect(pharmacyInvoice.status).toBe(200);
    expect(readString(pharmacyInvoice.body, 'notes')).toBe('الكمية المتاحة أقل من المطلوب');
    const locked = await request(baseUrl, `/admin/invoices/${invoiceId}/items/${readNumber(changedItem, 'id')}`, {
      method: 'PATCH',
      token: adminToken,
      body: { paidQuantity: 3 },
    });
    expect(locked.status).toBe(400);
    expect(readString(locked.body, 'code')).toBe('INVOICE_NOT_PENDING');
  });
  it('approves an unchanged invoice without notes', async () => {
    const submitted = await request(baseUrl, '/pharmacy/orders', {
      method: 'POST',
      token: pharmacyToken,
      body: { items: [{ productId: secondProductId, paidQuantity: 2 }] },
    });
    expect(submitted.status).toBe(201);
    const invoiceId = readNumber(readArray(submitted.body, 'invoices')[0], 'id');
    const approved = await request(baseUrl, `/admin/invoices/${invoiceId}/approve`, { method: 'POST', token: adminToken, body: {} });
    expect(approved.status).toBe(200);
    expect(readString(approved.body, 'status')).toBe('APPROVED');
    expect(readNullable(approved.body, 'notes')).toBeNull();
    expect(approved.body && isRecord(approved.body) ? approved.body.isModified : null).toBe(false);
    expect(await readReserved(secondProductId)).toBe(2);
  });
  async function readReserved(productId: number): Promise<number> {
    const product = await request(baseUrl, `/admin/products/${productId}`, { token: adminToken });
    return readNumber(findStock(product.body, warehouseId), 'reservedQuantity');
  }
});

function productBody(manufacturerId: number, warehouseId: number, barcode: string, offerActive: boolean): object {
  return {
    name: `Review ${barcode}`,
    barcode,
    manufacturerId,
    activeIngredient: 'Paracetamol',
    minimumOrderQuantity: 1,
    maximumOrderQuantity: 20,
    lowQuantityThreshold: 2,
    pharmacyPriceUsd: '2.50',
    pharmacyPriceSyp: '15000.00',
    consumerPriceUsd: '3.00',
    consumerPriceSyp: '20000.00',
    calculateSypFromRate: false,
    invoiceCurrency: 'SYP',
    category: ProductCategory.NATIONAL_MEDICINE,
    offerActive,
    offerPaidUnits: offerActive ? 4 : undefined,
    offerFreeUnits: offerActive ? 1 : undefined,
    offerStartsAt: offerActive ? '2026-11-01T00:00:00.000Z' : undefined,
    offerEndsAt: offerActive ? '2027-12-01T00:00:00.000Z' : undefined,
    stocks: [{ warehouseId, quantity: 40, isPrimary: true }],
  };
}

async function request(baseUrl: string, path: string, input: { method?: string; token?: string; body?: object }): Promise<{ status: number; body: unknown }> {
  const headers: Record<string, string> = {};
  if (input.body) {
    headers['content-type'] = 'application/json';
  }
  if (input.token) {
    headers.authorization = `Bearer ${input.token}`;
  }
  const response = await fetch(`${baseUrl}${path}`, {
    method: input.method ?? 'GET',
    headers,
    body: input.body ? JSON.stringify(input.body) : undefined,
  });
  const body: unknown = await response.json().catch(() => null);
  return { status: response.status, body };
}

function readString(body: unknown, key: string): string {
  if (!isRecord(body) || typeof body[key] !== 'string') {
    throw new Error(`The response did not include ${key}`);
  }
  return body[key];
}

function readNumber(body: unknown, key: string): number {
  if (!isRecord(body) || typeof body[key] !== 'number') {
    throw new Error(`The response did not include ${key}`);
  }
  return body[key];
}

function readNullable(body: unknown, key: string): unknown {
  if (!isRecord(body) || !(key in body)) {
    throw new Error(`The response did not include ${key}`);
  }
  return body[key];
}

function findStock(body: unknown, stockWarehouseId: number): Record<string, unknown> {
  const stock = readArray(body, 'stocks').find((item) => item.warehouseId === stockWarehouseId);
  if (!stock) {
    throw new Error(`The warehouse ${stockWarehouseId} stock was missing`);
  }
  return stock;
}

function readArray(body: unknown, key: string): Record<string, unknown>[] {
  if (!isRecord(body) || !Array.isArray(body[key]) || !body[key].every(isRecord)) {
    throw new Error(`The response did not include ${key}`);
  }
  return body[key];
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null;
}
