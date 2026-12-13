import { afterAll, beforeAll, describe, expect, it } from '@jest/globals';
import { NestFactory } from '@nestjs/core';
import { NestExpressApplication } from '@nestjs/platform-express';
import { AddressInfo } from 'net';
import { configureApp } from '@/main';
import { AppModule } from '@/app.module';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';
import { loadPharmacyPlace, pharmacyAccountBody, syrianMobile, type PharmacyPlace } from './support/pharmacy-account';

describe('Accounts', () => {
  let app: NestExpressApplication;
  let baseUrl = '';
  let adminToken = '';
  let pharmacyId = 0;
  let driverId = 0;
  const suffix = `${Date.now()}${Math.floor(Math.random() * 1000)}`.slice(-8);
  const pharmacyMobile = syrianMobile(suffix, 1);
  const driverMobile = syrianMobile(suffix, 2);
  let place: PharmacyPlace;
  beforeAll(async () => {
    app = await NestFactory.create<NestExpressApplication>(AppModule, { bodyParser: false });
    await configureApp(app);
    await app.listen(0);
    const address = app.getHttpServer().address() as AddressInfo;
    baseUrl = `http://127.0.0.1:${address.port}`;
  });
  afterAll(async () => {
    await app.close();
  });
  it('signs in the bootstrap administrator and hides the password hash', async () => {
    const response = await fetch(`${baseUrl}/admin/auth/sign-in`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        mobileNumber: process.env.ADMIN_MOBILE,
        password: process.env.ADMIN_PASSWORD,
      }),
    });
    expect(response.status).toBe(200);
    const body = await response.json() as { accessToken: string };
    adminToken = body.accessToken;
    expect(adminToken.length).toBeGreaterThan(20);
    const me = await fetch(`${baseUrl}/admin/auth/me`, { headers: { authorization: `Bearer ${adminToken}` } });
    const profile = await me.json() as { role: string; passwordHash?: string };
    expect(me.status).toBe(200);
    expect(profile.role).toBe('ADMIN');
    expect(profile.passwordHash).toBeUndefined();
  });
  it('creates a pharmacy and a driver, then lets the driver sign in', async () => {
    place = await loadPharmacyPlace(baseUrl, adminToken);
    const pharmacy = await fetch(`${baseUrl}/admin/pharmacies`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', authorization: `Bearer ${adminToken}` },
      body: JSON.stringify(pharmacyAccountBody({
        name: 'Al Shifa Pharmacy',
        mobileNumber: pharmacyMobile,
        password: 'pharmacy-password',
        place,
        addressDetail: 'Baghdad Street',
      })),
    });
    expect(pharmacy.status).toBe(201);
    const pharmacyBody = await pharmacy.json() as { id: number };
    pharmacyId = pharmacyBody.id;
    const driver = await fetch(`${baseUrl}/admin/drivers`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', authorization: `Bearer ${adminToken}` },
      body: JSON.stringify({ name: 'Ahmad Ali', mobileNumber: driverMobile, password: 'driver-password' }),
    });
    expect(driver.status).toBe(201);
    const driverBody = await driver.json() as { id: number };
    driverId = driverBody.id;
    const signIn = await fetch(`${baseUrl}/driver/auth/sign-in`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ mobileNumber: driverMobile, password: 'driver-password' }),
    });
    expect(signIn.status).toBe(200);
    const duplicate = await fetch(`${baseUrl}/admin/pharmacies`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', authorization: `Bearer ${adminToken}` },
      body: JSON.stringify(pharmacyAccountBody({
        name: 'Second Pharmacy',
        mobileNumber: pharmacyMobile,
        password: 'pharmacy-password',
        place,
        addressDetail: 'Other Street',
      })),
    });
    expect(duplicate.status).toBe(409);
  });
  it('finds a pharmacy or driver by name, mobile, address, or id', async () => {
    const byMobile = await fetch(`${baseUrl}/admin/pharmacies?search=${pharmacyMobile}`, {
      headers: { authorization: `Bearer ${adminToken}` },
    });
    expect(byMobile.status).toBe(200);
    const mobilePage = await byMobile.json() as { total: number; items: { id: number; address: string }[] };
    expect(mobilePage.total).toBe(1);
    expect(mobilePage.items[0]?.id).toBe(pharmacyId);
    expect(mobilePage.items[0]?.address).toBe(`${place.governorateName}، ${place.areaName}، Baghdad Street`);
    const byName = await fetch(`${baseUrl}/admin/pharmacies?search=${encodeURIComponent('Al Shifa')}`, {
      headers: { authorization: `Bearer ${adminToken}` },
    });
    const namePage = await byName.json() as { items: { id: number }[] };
    expect(namePage.items.some((item) => item.id === pharmacyId)).toBe(true);
    const byAddress = await fetch(`${baseUrl}/admin/pharmacies?search=${encodeURIComponent('Baghdad Street')}`, {
      headers: { authorization: `Bearer ${adminToken}` },
    });
    const addressPage = await byAddress.json() as { items: { id: number }[] };
    expect(addressPage.items.some((item) => item.id === pharmacyId)).toBe(true);
    const byId = await fetch(`${baseUrl}/admin/pharmacies?search=${pharmacyId}`, {
      headers: { authorization: `Bearer ${adminToken}` },
    });
    const idPage = await byId.json() as { items: { id: number }[] };
    expect(idPage.items.some((item) => item.id === pharmacyId)).toBe(true);
    const disabled = await fetch(`${baseUrl}/admin/pharmacies?status=DISABLED&search=${pharmacyMobile}`, {
      headers: { authorization: `Bearer ${adminToken}` },
    });
    const disabledPage = await disabled.json() as { total: number };
    expect(disabledPage.total).toBe(0);
    const missing = await fetch(`${baseUrl}/admin/pharmacies?search=${encodeURIComponent(`missing-${suffix}`)}`, {
      headers: { authorization: `Bearer ${adminToken}` },
    });
    const missingPage = await missing.json() as { total: number };
    expect(missingPage.total).toBe(0);
    const byDriverMobile = await fetch(`${baseUrl}/admin/drivers?search=${driverMobile}`, {
      headers: { authorization: `Bearer ${adminToken}` },
    });
    expect(byDriverMobile.status).toBe(200);
    const driverPage = await byDriverMobile.json() as { total: number; items: { id: number; name: string }[] };
    expect(driverPage.total).toBe(1);
    expect(driverPage.items[0]?.id).toBe(driverId);
    expect(driverPage.items[0]?.name).toBe('Ahmad Ali');
  });
  it('updates a pharmacy and a driver, and replaces the driver password', async () => {
    const pharmacy = await fetch(`${baseUrl}/admin/pharmacies/${pharmacyId}`, {
      method: 'PATCH',
      headers: { 'content-type': 'application/json', authorization: `Bearer ${adminToken}` },
      body: JSON.stringify({
        name: 'Al Shifa Updated',
        licenseHolderName: 'Updated Holder',
        mobileNumber: pharmacyMobile,
        governorateId: place.governorateId,
        areaId: place.areaId,
        addressDetail: 'Updated Street',
      }),
    });
    expect(pharmacy.status).toBe(200);
    const pharmacyBody = await pharmacy.json() as { name: string; address: string };
    expect(pharmacyBody.name).toBe('Al Shifa Updated');
    expect(pharmacyBody.address).toBe(`${place.governorateName}، ${place.areaName}، Updated Street`);
    const driver = await fetch(`${baseUrl}/admin/drivers/${driverId}`, {
      method: 'PATCH',
      headers: { 'content-type': 'application/json', authorization: `Bearer ${adminToken}` },
      body: JSON.stringify({ name: 'Ahmad Updated', mobileNumber: driverMobile, password: 'driver-password-2' }),
    });
    expect(driver.status).toBe(200);
    const driverBody = await driver.json() as { name: string };
    expect(driverBody.name).toBe('Ahmad Updated');
    const oldPassword = await fetch(`${baseUrl}/driver/auth/sign-in`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ mobileNumber: driverMobile, password: 'driver-password' }),
    });
    expect(oldPassword.status).toBe(401);
    const newPassword = await fetch(`${baseUrl}/driver/auth/sign-in`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ mobileNumber: driverMobile, password: 'driver-password-2' }),
    });
    expect(newPassword.status).toBe(200);
    const restored = await fetch(`${baseUrl}/admin/drivers/${driverId}`, {
      method: 'PATCH',
      headers: { 'content-type': 'application/json', authorization: `Bearer ${adminToken}` },
      body: JSON.stringify({ name: 'Ahmad Ali', mobileNumber: driverMobile, password: 'driver-password' }),
    });
    expect(restored.status).toBe(200);
    const clash = await fetch(`${baseUrl}/admin/pharmacies/${pharmacyId}`, {
      method: 'PATCH',
      headers: { 'content-type': 'application/json', authorization: `Bearer ${adminToken}` },
      body: JSON.stringify({
        name: 'Al Shifa Updated',
        licenseHolderName: 'Updated Holder',
        mobileNumber: driverMobile,
        governorateId: place.governorateId,
        areaId: place.areaId,
        addressDetail: 'Updated Street',
      }),
    });
    expect(clash.status).toBe(409);
  });
  it('rejects a wrong password, a missing token, and a driver calling an admin route', async () => {
    const wrongPassword = await fetch(`${baseUrl}/admin/auth/sign-in`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ mobileNumber: process.env.ADMIN_MOBILE, password: 'not-the-password' }),
    });
    expect(wrongPassword.status).toBe(401);
    const missing = await fetch(`${baseUrl}/admin/auth/me`);
    expect(missing.status).toBe(401);
    const driverSignIn = await fetch(`${baseUrl}/driver/auth/sign-in`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ mobileNumber: driverMobile, password: 'driver-password' }),
    });
    const driverToken = await driverSignIn.json() as { accessToken: string };
    const forbidden = await fetch(`${baseUrl}/admin/pharmacies/1`, {
      headers: { authorization: `Bearer ${driverToken.accessToken}` },
    });
    expect(forbidden.status).toBe(403);
    const disabled = await fetch(`${baseUrl}/admin/drivers/${driverId}/status`, {
      method: 'PATCH',
      headers: { 'content-type': 'application/json', authorization: `Bearer ${adminToken}` },
      body: JSON.stringify({ status: AccountStatus.DISABLED }),
    });
    expect(disabled.status).toBe(200);
    const blocked = await fetch(`${baseUrl}/driver/auth/sign-in`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ mobileNumber: driverMobile, password: 'driver-password' }),
    });
    expect(blocked.status).toBe(401);
  });
  it('keeps a self-registered pharmacy pending until an administrator reviews it', async () => {
    const mobile = syrianMobile(suffix, 3);
    const registered = await fetch(`${baseUrl}/pharmacy/registrations`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(pharmacyAccountBody({
        name: 'Pending Pharmacy',
        mobileNumber: mobile,
        password: 'pharmacy-password',
        place,
        addressDetail: 'بناء النور، طابق ١',
      })),
    });
    expect(registered.status).toBe(201);
    const created = await registered.json() as { id: number; status: string };
    expect(created.status).toBe('PENDING');
    const blocked = await fetch(`${baseUrl}/pharmacy/auth/sign-in`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ mobileNumber: mobile, password: 'pharmacy-password' }),
    });
    expect(blocked.status).toBe(401);
    const pendingBody = await blocked.json() as { code: string };
    expect(pendingBody.code).toBe('ACCOUNT_PENDING');
    const rejected = await fetch(`${baseUrl}/admin/pharmacies/${created.id}/review`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', authorization: `Bearer ${adminToken}` },
      body: JSON.stringify({ decision: 'REJECT', reason: 'الرخصة غير واضحة' }),
    });
    expect(rejected.status).toBe(201);
    const rejectedSignIn = await fetch(`${baseUrl}/pharmacy/auth/sign-in`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ mobileNumber: mobile, password: 'pharmacy-password' }),
    });
    const rejectedBody = await rejectedSignIn.json() as { code: string; message: string };
    expect(rejectedBody.code).toBe('ACCOUNT_REJECTED');
    expect(rejectedBody.message).toContain('الرخصة غير واضحة');
  });
});
