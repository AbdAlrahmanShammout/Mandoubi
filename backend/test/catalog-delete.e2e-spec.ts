import { afterAll, beforeAll, describe, expect, it } from '@jest/globals';
import { NestFactory } from '@nestjs/core';
import { NestExpressApplication } from '@nestjs/platform-express';
import { AddressInfo } from 'net';
import { configureApp } from '@/main';
import { AppModule } from '@/app.module';
import { loadPharmacyPlace, pharmacyAccountBody, syrianMobile } from './support/pharmacy-account';

describe('Catalog delete', () => {
  let app: NestExpressApplication;
  let baseUrl = '';
  let adminToken = '';
  let pharmacyToken = '';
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
    await request(baseUrl, '/admin/pharmacies', {
      method: 'POST',
      token: adminToken,
      body: pharmacyAccountBody({
        name: `Delete Pharmacy ${suffix}`,
        mobileNumber: syrianMobile(suffix, 1),
        password: 'pharmacy-password',
        place: await loadPharmacyPlace(baseUrl, adminToken),
        addressDetail: 'Baghdad Street',
      }),
    });
    const session = await request(baseUrl, '/pharmacy/auth/sign-in', {
      method: 'POST',
      body: { mobileNumber: syrianMobile(suffix, 1), password: 'pharmacy-password' },
    });
    pharmacyToken = readString(session.body, 'accessToken');
  });
  afterAll(async () => {
    await app.close();
  });
  it('deletes unused catalog records and refuses a delete while a relation remains', async () => {
    const unusedManufacturer = await request(baseUrl, '/admin/manufacturers', {
      method: 'POST',
      token: adminToken,
      body: { name: `Unused Maker ${suffix}` },
    });
    const unusedWarehouse = await request(baseUrl, '/admin/warehouses', {
      method: 'POST',
      token: adminToken,
      body: { name: `Unused Warehouse ${suffix}`, address: 'Industrial Zone' },
    });
    const unusedProduct = await request(baseUrl, '/admin/products', {
      method: 'POST',
      token: adminToken,
      body: productBody(readNumber(unusedManufacturer.body, 'id'), readNumber(unusedWarehouse.body, 'id'), `DELU${suffix}`),
    });
    expect(unusedProduct.status).toBe(201);
    const deletedProduct = await request(baseUrl, `/admin/products/${readNumber(unusedProduct.body, 'id')}`, { method: 'DELETE', token: adminToken });
    expect(deletedProduct.status).toBe(204);
    const missingProduct = await request(baseUrl, `/admin/products/${readNumber(unusedProduct.body, 'id')}`, { token: adminToken });
    expect(missingProduct.status).toBe(404);
    const deletedWarehouse = await request(baseUrl, `/admin/warehouses/${readNumber(unusedWarehouse.body, 'id')}`, { method: 'DELETE', token: adminToken });
    expect(deletedWarehouse.status).toBe(204);
    const deletedManufacturer = await request(baseUrl, `/admin/manufacturers/${readNumber(unusedManufacturer.body, 'id')}`, { method: 'DELETE', token: adminToken });
    expect(deletedManufacturer.status).toBe(204);
    const manufacturer = await request(baseUrl, '/admin/manufacturers', {
      method: 'POST',
      token: adminToken,
      body: { name: `Linked Maker ${suffix}` },
    });
    const warehouse = await request(baseUrl, '/admin/warehouses', {
      method: 'POST',
      token: adminToken,
      body: { name: `Linked Warehouse ${suffix}`, address: 'Airport Road' },
    });
    const product = await request(baseUrl, '/admin/products', {
      method: 'POST',
      token: adminToken,
      body: productBody(readNumber(manufacturer.body, 'id'), readNumber(warehouse.body, 'id'), `DELL${suffix}`),
    });
    expect(product.status).toBe(201);
    const blockedManufacturer = await request(baseUrl, `/admin/manufacturers/${readNumber(manufacturer.body, 'id')}`, { method: 'DELETE', token: adminToken });
    expect(blockedManufacturer.status).toBe(400);
    expect(readString(blockedManufacturer.body, 'code')).toBe('MANUFACTURER_HAS_PRODUCTS');
    const blockedWarehouse = await request(baseUrl, `/admin/warehouses/${readNumber(warehouse.body, 'id')}`, { method: 'DELETE', token: adminToken });
    expect(blockedWarehouse.status).toBe(400);
    expect(readString(blockedWarehouse.body, 'code')).toBe('WAREHOUSE_HAS_PRODUCTS');
    const submitted = await request(baseUrl, '/pharmacy/orders', {
      method: 'POST',
      token: pharmacyToken,
      body: { items: [{ productId: readNumber(product.body, 'id'), paidQuantity: 1 }] },
    });
    expect(submitted.status).toBe(201);
    const blockedProduct = await request(baseUrl, `/admin/products/${readNumber(product.body, 'id')}`, { method: 'DELETE', token: adminToken });
    expect(blockedProduct.status).toBe(400);
    expect(readString(blockedProduct.body, 'code')).toBe('PRODUCT_HAS_INVOICES');
  });
});

function productBody(manufacturerId: number, warehouseId: number, barcode: string): object {
  return {
    name: `Delete ${barcode}`,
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
    category: 'NATIONAL_MEDICINE',
    stocks: [{ warehouseId, quantity: 10, isPrimary: true }],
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

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null;
}
