import { randomBytes, scrypt } from 'node:crypto';
import {
  AccountRole,
  AccountStatus,
  AuditAction,
  DeliveryResult,
  InvoiceCurrency,
  InvoiceStatus,
  NonDeliveryReason,
  NotificationAudience,
  NotificationKind,
  PaymentKind,
  PaymentMethod,
  Prisma,
  PrismaClient,
  ProductAvailability,
  ProductCategory,
  RecordStatus,
} from '@prisma/client';
import { DAMASCUS_AREAS, DAMASCUS_GOVERNORATE_NAME, SYRIAN_GOVERNORATES } from '../src/modules/location/constants/syrian-locations.constant.ts';

/** Shared sign-in password for the seeded pharmacies and drivers. The admin account is left as it is. */
const DEMO_PASSWORD = 'Demo1234';
const RATE = '15000.0000';

const CLEARED_TABLES = [
  'audit_entries',
  'notifications',
  'driver_settlement_lines',
  'driver_settlements',
  'payment_allocations',
  'payments',
  'return_records',
  'delivery_events',
  'delivery_assignments',
  'invoice_items',
  'invoices',
  'orders',
  'pharmacy_sessions',
  'product_stocks',
  'products',
  'warehouses',
  'manufacturers',
  'rejection_reasons',
  'drivers',
  'pharmacies',
] as const;

/**
 * Replaces leftover test rows with one coherent wholesale dataset. The bootstrap admin stays.
 */
async function main(): Promise<void> {
  const prisma = new PrismaClient();
  const admin = await prisma.user.findFirst({ where: { role: AccountRole.ADMIN, deletedAt: null } });
  if (!admin) {
    throw new Error('Sign in once as the bootstrap admin before seeding');
  }
  const passwordHash = await hashPassword(DEMO_PASSWORD);
  await prisma.$transaction(
    async (tx) => {
      await clearOperationalData(tx);
      await restartSequences(tx);
      await tx.exchangeRate.upsert({
        where: { id: 1 },
        create: { id: 1, usdToSyp: RATE },
        update: { usdToSyp: RATE },
      });
      await seedCatalog(tx, admin.id, passwordHash);
    },
    { timeout: 60_000 },
  );
  await prisma.$disconnect();
}

async function clearOperationalData(tx: Prisma.TransactionClient): Promise<void> {
  await tx.auditEntry.deleteMany();
  await tx.notification.deleteMany();
  await tx.driverSettlementLine.deleteMany();
  await tx.driverSettlement.deleteMany();
  await tx.paymentAllocation.deleteMany();
  await tx.payment.deleteMany();
  await tx.returnRecord.deleteMany();
  await tx.deliveryEvent.deleteMany();
  await tx.deliveryAssignment.deleteMany();
  await tx.invoiceItem.deleteMany();
  await tx.invoice.deleteMany();
  await tx.order.deleteMany();
  await tx.pharmacySession.deleteMany();
  await tx.user.deleteMany({ where: { role: { not: AccountRole.ADMIN } } });
  await tx.productStock.deleteMany();
  await tx.product.deleteMany();
  await tx.warehouse.deleteMany();
  await tx.manufacturer.deleteMany();
  await tx.rejectionReason.deleteMany();
  await tx.driver.deleteMany();
  await tx.pharmacy.deleteMany();
}

async function restartSequences(tx: Prisma.TransactionClient): Promise<void> {
  for (const table of CLEARED_TABLES) {
    await tx.$executeRawUnsafe(`SELECT setval(pg_get_serial_sequence('${table}', 'id'), 1, false)`);
  }
  await tx.$executeRawUnsafe(`SELECT setval(pg_get_serial_sequence('users', 'id'), (SELECT MAX(id) FROM users))`);
}

async function seedCatalog(tx: Prisma.TransactionClient, adminId: number, passwordHash: string): Promise<void> {
  const offerStart = daysFromToday(-30);
  const offerEnd = daysFromToday(180);
  const manufacturers = {
    ibnSina: await manufacturer(tx, 'ابن سينا'),
    unipharma: await manufacturer(tx, 'يونيفارما'),
    dimas: await manufacturer(tx, 'الدوائية'),
    amifar: await manufacturer(tx, 'أميفار'),
    medco: await manufacturer(tx, 'ميديكو'),
    sanofi: await manufacturer(tx, 'سانوفي'),
    pfizer: await manufacturer(tx, 'فايزر'),
    supplies: await manufacturer(tx, 'المستلزمات الطبية'),
    pharmax: await manufacturer(tx, 'فارمكس', RecordStatus.DISABLED),
  };
  const homs = await warehouse(tx, 'مستودع حمص الرئيسي', 'حمص، المشتل');
  const damascus = await warehouse(tx, 'مستودع دمشق', 'دمشق، القابون');
  const outOfStock = await tx.rejectionReason.create({ data: { label: 'نفد المخزون' } });
  await tx.rejectionReason.create({ data: { label: 'المنتج متوقف مؤقتاً' } });
  const products = {
    paracetamol: await product(tx, {
      name: 'باراسيتامول 500 ملغ',
      barcode: '6281001100001',
      manufacturerId: manufacturers.ibnSina,
      activeIngredient: 'Paracetamol',
      category: ProductCategory.NATIONAL_MEDICINE,
      currency: InvoiceCurrency.SYP,
      pharmacyUsd: '0.30',
      pharmacySyp: '4500.00',
      consumerUsd: '0.37',
      consumerSyp: '5500.00',
      fromRate: false,
      quantity: 180,
      reserved: 0,
      warehouseId: homs,
      offer: { paid: 4, free: 1, startsAt: offerStart, endsAt: offerEnd },
    }),
    amoxicillin: await product(tx, {
      name: 'أموكسيسيلين 500 ملغ',
      barcode: '6281001100002',
      manufacturerId: manufacturers.unipharma,
      activeIngredient: 'Amoxicillin',
      category: ProductCategory.NATIONAL_MEDICINE,
      currency: InvoiceCurrency.SYP,
      pharmacyUsd: '0.80',
      pharmacySyp: '12000.00',
      consumerUsd: '1.00',
      consumerSyp: '15000.00',
      fromRate: false,
      quantity: 40,
      reserved: 0,
      warehouseId: homs,
    }),
    ibuprofen: await product(tx, {
      name: 'إيبوبروفين 400 ملغ',
      barcode: '6281001100003',
      manufacturerId: manufacturers.dimas,
      activeIngredient: 'Ibuprofen',
      category: ProductCategory.NATIONAL_MEDICINE,
      currency: InvoiceCurrency.SYP,
      pharmacyUsd: '0.47',
      pharmacySyp: '7000.00',
      consumerUsd: '0.57',
      consumerSyp: '8500.00',
      fromRate: false,
      quantity: 55,
      reserved: 0,
      warehouseId: homs,
    }),
    omeprazole: await product(tx, {
      name: 'أوميبرازول 20 ملغ',
      barcode: '6281001100004',
      manufacturerId: manufacturers.amifar,
      activeIngredient: 'Omeprazole',
      category: ProductCategory.NATIONAL_MEDICINE,
      currency: InvoiceCurrency.SYP,
      pharmacyUsd: '1.20',
      pharmacySyp: '18000.00',
      consumerUsd: '1.47',
      consumerSyp: '22000.00',
      fromRate: false,
      quantity: 36,
      reserved: 2,
      warehouseId: homs,
    }),
    amlodipine: await product(tx, {
      name: 'أملوديبين 5 ملغ',
      barcode: '6281001100005',
      manufacturerId: manufacturers.medco,
      activeIngredient: 'Amlodipine',
      category: ProductCategory.NATIONAL_MEDICINE,
      currency: InvoiceCurrency.SYP,
      pharmacyUsd: '0.60',
      pharmacySyp: '9000.00',
      consumerUsd: '0.73',
      consumerSyp: '11000.00',
      fromRate: false,
      quantity: 48,
      reserved: 3,
      warehouseId: homs,
    }),
    cetirizine: await product(tx, {
      name: 'سيتريزين 10 ملغ',
      barcode: '6281001100006',
      manufacturerId: manufacturers.pharmax,
      activeIngredient: 'Cetirizine',
      category: ProductCategory.NATIONAL_MEDICINE,
      currency: InvoiceCurrency.SYP,
      pharmacyUsd: '0.40',
      pharmacySyp: '6000.00',
      consumerUsd: '0.50',
      consumerSyp: '7500.00',
      fromRate: false,
      quantity: 4,
      reserved: 0,
      warehouseId: homs,
      availability: ProductAvailability.UNAVAILABLE,
    }),
    vitaminD: await product(tx, {
      name: 'فيتامين د 1000',
      barcode: '6281001100007',
      manufacturerId: manufacturers.ibnSina,
      activeIngredient: 'Cholecalciferol',
      category: ProductCategory.NATIONAL_MEDICINE,
      currency: InvoiceCurrency.SYP,
      pharmacyUsd: '0.53',
      pharmacySyp: '8000.00',
      consumerUsd: '0.67',
      consumerSyp: '10000.00',
      fromRate: false,
      quantity: 24,
      reserved: 0,
      warehouseId: homs,
      status: RecordStatus.DISABLED,
    }),
    augmentin: await product(tx, {
      name: 'أوغمنتين 1 غ',
      barcode: '6281001100008',
      manufacturerId: manufacturers.sanofi,
      activeIngredient: 'Amoxicillin and clavulanic acid',
      category: ProductCategory.FOREIGN_MEDICINE,
      currency: InvoiceCurrency.USD,
      pharmacyUsd: '8.50',
      pharmacySyp: '127500.00',
      consumerUsd: '11.00',
      consumerSyp: '165000.00',
      fromRate: true,
      quantity: 18,
      reserved: 0,
      warehouseId: homs,
    }),
    losartan: await product(tx, {
      name: 'لوسارتان 50 ملغ',
      barcode: '6281001100009',
      manufacturerId: manufacturers.pfizer,
      activeIngredient: 'Losartan',
      category: ProductCategory.FOREIGN_MEDICINE,
      currency: InvoiceCurrency.USD,
      pharmacyUsd: '3.25',
      pharmacySyp: '48750.00',
      consumerUsd: '4.50',
      consumerSyp: '67500.00',
      fromRate: true,
      quantity: 22,
      reserved: 4,
      warehouseId: damascus,
    }),
    gloves: await product(tx, {
      name: 'قفازات فحص',
      barcode: '6281001100010',
      manufacturerId: manufacturers.supplies,
      activeIngredient: 'Nitrile gloves',
      category: ProductCategory.ACCESSORY,
      currency: InvoiceCurrency.SYP,
      pharmacyUsd: '1.67',
      pharmacySyp: '25000.00',
      consumerUsd: '2.00',
      consumerSyp: '30000.00',
      fromRate: false,
      quantity: 90,
      reserved: 0,
      warehouseId: homs,
      extraWarehouseId: damascus,
      extraQuantity: 20,
    }),
    masks: await product(tx, {
      name: 'كمامات طبية',
      barcode: '6281001100011',
      manufacturerId: manufacturers.supplies,
      activeIngredient: 'Medical masks',
      category: ProductCategory.ACCESSORY,
      currency: InvoiceCurrency.SYP,
      pharmacyUsd: '1.00',
      pharmacySyp: '15000.00',
      consumerUsd: '1.20',
      consumerSyp: '18000.00',
      fromRate: false,
      quantity: 40,
      reserved: 3,
      warehouseId: homs,
      lowQuantityThreshold: 8,
    }),
    syringes: await product(tx, {
      name: 'سيرنغ 5 مل',
      barcode: '6281001100012',
      manufacturerId: manufacturers.supplies,
      activeIngredient: 'Disposable syringe',
      category: ProductCategory.ACCESSORY,
      currency: InvoiceCurrency.SYP,
      pharmacyUsd: '0.53',
      pharmacySyp: '8000.00',
      consumerUsd: '0.67',
      consumerSyp: '10000.00',
      fromRate: false,
      quantity: 12,
      reserved: 0,
      warehouseId: homs,
      lowQuantityThreshold: 20,
    }),
  };
  const catalog = { homs, damascus, products };
  const places = await ensureLocations(tx);
  const noor = await account(tx, { kind: 'pharmacy', name: 'صيدلية النور', licenseHolderName: 'نور الدين', mobile: '0999111001', governorateId: places.governorateId, areaId: places.areas['المزة'], addressDetail: 'شارع الحضارة، بناء النور، طابق أرضي', passwordHash });
  const shifa = await account(tx, { kind: 'pharmacy', name: 'صيدلية الشفاء', licenseHolderName: 'سامر شحادة', mobile: '0999111002', governorateId: places.governorateId, areaId: places.areas['كفرسوسة'], addressDetail: 'شارع الجلاء، بناء الشفاء', passwordHash });
  const amal = await account(tx, { kind: 'pharmacy', name: 'صيدلية الأمل', licenseHolderName: 'ليلى حسن', mobile: '0999111003', governorateId: places.governorateId, areaId: places.areas['الميدان'], addressDetail: 'سوق الميدان، بناء الأمل', passwordHash });
  const hayat = await account(tx, { kind: 'pharmacy', name: 'صيدلية الحياة', licenseHolderName: 'حسام الخطيب', mobile: '0999111004', governorateId: places.governorateId, areaId: places.areas['المزة'], addressDetail: 'أوتوستراد المزة، بناء الحياة', passwordHash });
  await account(tx, { kind: 'pharmacy', name: 'صيدلية الياسمين', licenseHolderName: 'ريم قاسم', mobile: '0999111005', governorateId: places.governorateId, areaId: places.areas['المالكي'], addressDetail: 'شارع المالكي، بناء الياسمين', passwordHash, status: AccountStatus.DISABLED });
  const ahmad = await account(tx, { kind: 'driver', name: 'أحمد الخطيب', mobile: '0999222001', passwordHash });
  const samer = await account(tx, { kind: 'driver', name: 'سامر الحسن', mobile: '0999222002', passwordHash });
  const lina = await account(tx, { kind: 'driver', name: 'لينا عباس', mobile: '0999222003', passwordHash });
  await account(tx, { kind: 'driver', name: 'مازن درويش', mobile: '0999222004', passwordHash, status: AccountStatus.DISABLED });
  await seedOrders(tx, {
    adminId,
    outOfStockId: outOfStock.id,
    noor,
    shifa,
    amal,
    hayat,
    ahmad,
    samer,
    lina,
    homs: catalog.homs,
    damascus: catalog.damascus,
    products: catalog.products,
  });
}

interface SeedContext {
  readonly adminId: number;
  readonly outOfStockId: number;
  readonly noor: number;
  readonly shifa: number;
  readonly amal: number;
  readonly hayat: number;
  readonly ahmad: number;
  readonly samer: number;
  readonly lina: number;
  readonly homs: number;
  readonly damascus: number;
  readonly products: Record<string, number>;
}

async function seedOrders(tx: Prisma.TransactionClient, input: SeedContext): Promise<void> {
  const returnedMiss = await orderWithInvoice(tx, {
    pharmacyId: input.noor,
    createdAt: daysFromToday(-20),
    category: ProductCategory.ACCESSORY,
    status: InvoiceStatus.RETURNED_TO_WAREHOUSE,
    lines: [line(input.products.syringes, 'سيرنغ 5 مل', '6281001100012', 2, 0, '8000.00', '10000.00', InvoiceCurrency.SYP, '16000.00', input.homs)],
  });
  await closeDelivery(tx, {
    orderId: returnedMiss.orderId,
    invoiceId: returnedMiss.invoiceId,
    driverId: input.lina,
    adminId: input.adminId,
    result: DeliveryResult.NOT_DELIVERED,
    reason: NonDeliveryReason.PHARMACY_CLOSED,
    occurredAt: daysFromToday(-18),
    returned: true,
  });
  const returnedUnpaid = await orderWithInvoice(tx, {
    pharmacyId: input.shifa,
    createdAt: daysFromToday(-16),
    category: ProductCategory.NATIONAL_MEDICINE,
    status: InvoiceStatus.RETURNED_TO_WAREHOUSE,
    lines: [line(input.products.ibuprofen, 'إيبوبروفين 400 ملغ', '6281001100003', 1, 0, '7000.00', '8500.00', InvoiceCurrency.SYP, '7000.00', input.homs)],
  });
  await closeDelivery(tx, {
    orderId: returnedUnpaid.orderId,
    invoiceId: returnedUnpaid.invoiceId,
    driverId: input.samer,
    adminId: input.adminId,
    result: DeliveryResult.DELIVERED_UNPAID,
    recipientName: 'هبة يوسف',
    occurredAt: daysFromToday(-14),
    returned: true,
  });
  const settled = await orderWithInvoice(tx, {
    pharmacyId: input.amal,
    createdAt: daysFromToday(-12),
    category: ProductCategory.FOREIGN_MEDICINE,
    status: InvoiceStatus.DELIVERED_PAID,
    lines: [line(input.products.augmentin, 'أوغمنتين 1 غ', '6281001100008', 1, 0, '8.50', '11.00', InvoiceCurrency.USD, '8.50', input.homs)],
  });
  const settledPayment = await collect(tx, {
    pharmacyId: input.amal,
    driverId: input.samer,
    invoiceId: settled.invoiceId,
    currency: InvoiceCurrency.USD,
    amount: '8.50',
    receivedByName: 'سامر الحسن',
    occurredAt: daysFromToday(-11),
  });
  await tx.driverSettlement.create({
    data: {
      driverId: input.samer,
      currency: InvoiceCurrency.USD,
      amount: '8.50',
      receivedByName: 'قسم المحاسبة',
      occurredAt: daysFromToday(-10),
      lines: { create: [{ paymentId: settledPayment }] },
    },
  });
  await closeDelivery(tx, {
    orderId: settled.orderId,
    invoiceId: settled.invoiceId,
    driverId: input.samer,
    adminId: input.adminId,
    result: DeliveryResult.DELIVERED_PAID,
    recipientName: 'فادي نصور',
    note: 'دفع بالدولار',
    occurredAt: daysFromToday(-11),
  });
  const hayatOrder = await tx.order.create({ data: { pharmacyId: input.hayat, createdAt: daysFromToday(-7) } });
  const paid = await invoice(tx, hayatOrder.id, ProductCategory.NATIONAL_MEDICINE, InvoiceStatus.DELIVERED_PAID, [
    line(input.products.amoxicillin, 'أموكسيسيلين 500 ملغ', '6281001100002', 2, 0, '12000.00', '15000.00', InvoiceCurrency.SYP, '24000.00', input.homs),
  ]);
  await collect(tx, {
    pharmacyId: input.hayat,
    driverId: input.ahmad,
    invoiceId: paid,
    currency: InvoiceCurrency.SYP,
    amount: '24000.00',
    receivedByName: 'أحمد الخطيب',
    occurredAt: daysFromToday(-6),
  });
  await closeDelivery(tx, {
    orderId: hayatOrder.id,
    invoiceId: paid,
    driverId: input.ahmad,
    adminId: input.adminId,
    result: DeliveryResult.DELIVERED_PAID,
    recipientName: 'رنا الحسن',
    note: 'نقداً',
    occurredAt: daysFromToday(-6),
  });
  const unpaid = await invoice(tx, hayatOrder.id, ProductCategory.NATIONAL_MEDICINE, InvoiceStatus.DELIVERED_UNPAID, [
    line(input.products.paracetamol, 'باراسيتامول 500 ملغ', '6281001100001', 8, 2, '4500.00', '5500.00', InvoiceCurrency.SYP, '36000.00', input.homs, 4, 1),
  ]);
  await closeDelivery(tx, {
    orderId: hayatOrder.id,
    invoiceId: unpaid,
    driverId: input.samer,
    adminId: input.adminId,
    result: DeliveryResult.DELIVERED_UNPAID,
    recipientName: 'كريم ديب',
    occurredAt: daysFromToday(-6),
  });
  const missed = await invoice(tx, hayatOrder.id, ProductCategory.ACCESSORY, InvoiceStatus.NOT_DELIVERED, [
    line(input.products.masks, 'كمامات طبية', '6281001100011', 3, 0, '15000.00', '18000.00', InvoiceCurrency.SYP, '45000.00', input.homs),
  ]);
  await closeDelivery(tx, {
    orderId: hayatOrder.id,
    invoiceId: missed,
    driverId: input.lina,
    adminId: input.adminId,
    result: DeliveryResult.NOT_DELIVERED,
    reason: NonDeliveryReason.PHARMACY_CLOSED,
    note: 'المحل مغلق بعد الظهر',
    occurredAt: daysFromToday(-5),
  });
  const amalOrder = await tx.order.create({ data: { pharmacyId: input.amal, createdAt: daysFromToday(-2) } });
  const assignedInvoiceId = await invoice(tx, amalOrder.id, ProductCategory.NATIONAL_MEDICINE, InvoiceStatus.APPROVED, [
    line(input.products.omeprazole, 'أوميبرازول 20 ملغ', '6281001100004', 2, 0, '18000.00', '22000.00', InvoiceCurrency.SYP, '36000.00', input.homs),
  ]);
  await invoice(tx, amalOrder.id, ProductCategory.FOREIGN_MEDICINE, InvoiceStatus.APPROVED, [
    line(input.products.losartan, 'لوسارتان 50 ملغ', '6281001100009', 4, 0, '3.25', '4.50', InvoiceCurrency.USD, '13.00', input.damascus),
  ]);
  await tx.deliveryAssignment.create({ data: { orderId: amalOrder.id, driverId: input.ahmad, assignedByUserId: input.adminId, createdAt: daysFromToday(-1) } });
  const shifaOrder = await tx.order.create({ data: { pharmacyId: input.shifa, createdAt: daysFromToday(-1) } });
  await invoice(tx, shifaOrder.id, ProductCategory.NATIONAL_MEDICINE, InvoiceStatus.APPROVED, [
    line(input.products.amlodipine, 'أملوديبين 5 ملغ', '6281001100005', 3, 0, '9000.00', '11000.00', InvoiceCurrency.SYP, '27000.00', input.homs),
  ]);
  await invoice(tx, shifaOrder.id, ProductCategory.ACCESSORY, InvoiceStatus.REJECTED, [
    line(input.products.gloves, 'قفازات فحص', '6281001100010', 2, 0, '25000.00', '30000.00', InvoiceCurrency.SYP, '50000.00', input.homs),
  ], input.outOfStockId);
  const pendingOrder = await tx.order.create({ data: { pharmacyId: input.noor, createdAt: new Date() } });
  await invoice(tx, pendingOrder.id, ProductCategory.NATIONAL_MEDICINE, InvoiceStatus.PENDING, [
    line(input.products.paracetamol, 'باراسيتامول 500 ملغ', '6281001100001', 4, 1, '4500.00', '5500.00', InvoiceCurrency.SYP, '18000.00', input.homs, 4, 1),
    line(input.products.ibuprofen, 'إيبوبروفين 400 ملغ', '6281001100003', 2, 0, '7000.00', '8500.00', InvoiceCurrency.SYP, '14000.00', input.homs),
  ]);
  await invoice(tx, pendingOrder.id, ProductCategory.FOREIGN_MEDICINE, InvoiceStatus.PENDING, [
    line(input.products.augmentin, 'أوغمنتين 1 غ', '6281001100008', 2, 0, '8.50', '11.00', InvoiceCurrency.USD, '17.00', input.homs),
  ]);
  await tx.notification.createMany({
    data: [
      notice(NotificationKind.ORDER_SUBMITTED, 'طلب جديد', 'صيدلية النور أرسلت طلباً بفاتورتين', pendingOrder.id, null),
      notice(NotificationKind.INVOICE_APPROVED, 'فاتورة بانتظار التعيين', 'فاتورة أملوديبين لصيدلية الشفاء موافَق عليها', shifaOrder.id, daysFromToday(-1)),
      notice(NotificationKind.DELIVERY_UPDATED, 'تحصيل بانتظار التسليم', 'أحمد الخطيب ما زال يحمل 24000 ل.س', paid, null),
      notice(NotificationKind.AMOUNT_DUE, 'مبلغ غير محصّل', 'صيدلية الحياة عليها 36000 ل.س من باراسيتامول', unpaid, null),
    ],
  });
  await tx.auditEntry.createMany({
    data: [
      { actorUserId: input.adminId, action: AuditAction.INVOICE_STATUS_CHANGED, resourceType: 'invoice', resourceId: String(assignedInvoiceId), detail: { from: 'PENDING', to: 'APPROVED' }, createdAt: daysFromToday(-1) },
      { actorUserId: input.adminId, action: AuditAction.STOCK_QUANTITY_CHANGED, resourceType: 'product', resourceId: String(input.products.syringes), detail: { quantity: 12, lowQuantityThreshold: 20 }, createdAt: daysFromToday(-3) },
    ],
  });
}

function notice(kind: NotificationKind, title: string, body: string, resourceId: number, readAt: Date | null): Prisma.NotificationCreateManyInput {
  return { audience: NotificationAudience.ADMIN, audienceId: null, kind, title, body, resourceType: 'order', resourceId, readAt };
}

interface OrderSeed {
  readonly pharmacyId: number;
  readonly createdAt: Date;
  readonly category: ProductCategory;
  readonly status: InvoiceStatus;
  readonly lines: LineSeed[];
}

async function orderWithInvoice(tx: Prisma.TransactionClient, input: OrderSeed): Promise<{ orderId: number; invoiceId: number }> {
  const created = await tx.order.create({ data: { pharmacyId: input.pharmacyId, createdAt: input.createdAt } });
  const invoiceId = await invoice(tx, created.id, input.category, input.status, input.lines);
  return { orderId: created.id, invoiceId };
}

async function invoice(
  tx: Prisma.TransactionClient,
  orderId: number,
  category: ProductCategory,
  status: InvoiceStatus,
  lines: LineSeed[],
  rejectionReasonId?: number,
): Promise<number> {
  const created = await tx.invoice.create({
    data: {
      orderId,
      category,
      status,
      rejectionReasonId: rejectionReasonId ?? null,
      items: { create: lines.map((item) => item.data) },
    },
  });
  return created.id;
}

interface CloseDeliveryInput {
  readonly orderId: number;
  readonly invoiceId: number;
  readonly driverId: number;
  readonly adminId: number;
  readonly result: DeliveryResult;
  readonly occurredAt: Date;
  readonly recipientName?: string;
  readonly reason?: NonDeliveryReason;
  readonly note?: string;
  readonly returned?: boolean;
}

async function closeDelivery(tx: Prisma.TransactionClient, input: CloseDeliveryInput): Promise<void> {
  const existing = await tx.deliveryAssignment.findUnique({ where: { orderId: input.orderId } });
  const assignment = existing ?? await tx.deliveryAssignment.create({
    data: { orderId: input.orderId, driverId: input.driverId, assignedByUserId: input.adminId, createdAt: input.occurredAt },
  });
  await tx.deliveryEvent.create({
    data: {
      assignmentId: assignment.id,
      invoiceId: input.invoiceId,
      driverId: input.driverId,
      result: input.result,
      nonDeliveryReason: input.reason ?? null,
      recipientName: input.recipientName ?? null,
      note: input.note ?? null,
      occurredAt: input.occurredAt,
    },
  });
  if (input.returned) {
    await tx.returnRecord.create({ data: { invoiceId: input.invoiceId, createdAt: input.occurredAt } });
  }
}

interface CollectInput {
  readonly pharmacyId: number;
  readonly driverId: number;
  readonly invoiceId: number;
  readonly currency: InvoiceCurrency;
  readonly amount: string;
  readonly receivedByName: string;
  readonly occurredAt: Date;
}

async function collect(tx: Prisma.TransactionClient, input: CollectInput): Promise<number> {
  const payment = await tx.payment.create({
    data: {
      pharmacyId: input.pharmacyId,
      kind: PaymentKind.DRIVER_COLLECTION,
      currency: input.currency,
      amount: input.amount,
      receivedByName: input.receivedByName,
      paymentMethod: PaymentMethod.CASH,
      driverId: input.driverId,
      occurredAt: input.occurredAt,
      allocations: { create: [{ invoiceId: input.invoiceId, amount: input.amount, currency: input.currency }] },
    },
  });
  return payment.id;
}

interface LineSeed {
  readonly data: Prisma.InvoiceItemCreateWithoutInvoiceInput;
}

function line(
  productId: number,
  name: string,
  barcode: string,
  paid: number,
  free: number,
  unitPrice: string,
  consumerPrice: string,
  currency: InvoiceCurrency,
  lineAmount: string,
  warehouseId: number,
  offerPaid?: number,
  offerFree?: number,
): LineSeed {
  return {
    data: {
      product: { connect: { id: productId } },
      productName: name,
      barcode,
      paidQuantity: paid,
      freeQuantity: free,
      totalQuantity: paid + free,
      unitPrice,
      consumerUnitPrice: consumerPrice,
      currency,
      lineAmount,
      primaryWarehouse: { connect: { id: warehouseId } },
      offerPaidUnits: offerPaid ?? null,
      offerFreeUnits: offerFree ?? null,
    },
  };
}

interface ProductSeed {
  readonly name: string;
  readonly barcode: string;
  readonly manufacturerId: number;
  readonly activeIngredient: string;
  readonly category: ProductCategory;
  readonly currency: InvoiceCurrency;
  readonly pharmacyUsd: string;
  readonly pharmacySyp: string;
  readonly consumerUsd: string;
  readonly consumerSyp: string;
  readonly fromRate: boolean;
  readonly quantity: number;
  readonly reserved: number;
  readonly warehouseId: number;
  readonly extraWarehouseId?: number;
  readonly extraQuantity?: number;
  readonly availability?: ProductAvailability;
  readonly status?: RecordStatus;
  readonly lowQuantityThreshold?: number;
  readonly offer?: { readonly paid: number; readonly free: number; readonly startsAt: Date; readonly endsAt: Date };
}

async function product(tx: Prisma.TransactionClient, input: ProductSeed): Promise<number> {
  const created = await tx.product.create({
    data: {
      name: input.name,
      barcode: input.barcode,
      manufacturerId: input.manufacturerId,
      activeIngredient: input.activeIngredient,
      minimumOrderQuantity: 1,
      maximumOrderQuantity: 40,
      lowQuantityThreshold: input.lowQuantityThreshold ?? 10,
      pharmacyPriceUsd: input.pharmacyUsd,
      pharmacyPriceSyp: input.pharmacySyp,
      consumerPriceUsd: input.consumerUsd,
      consumerPriceSyp: input.consumerSyp,
      calculateSypFromRate: input.fromRate,
      invoiceCurrency: input.currency,
      category: input.category,
      offerActive: input.offer !== undefined,
      offerPaidUnits: input.offer?.paid ?? null,
      offerFreeUnits: input.offer?.free ?? null,
      offerStartsAt: input.offer?.startsAt ?? null,
      offerEndsAt: input.offer?.endsAt ?? null,
      availability: input.availability ?? ProductAvailability.AVAILABLE,
      status: input.status ?? RecordStatus.ACTIVE,
      stocks: {
        create: [
          { warehouseId: input.warehouseId, quantity: input.quantity, reservedQuantity: input.reserved, isPrimary: true },
          ...(input.extraWarehouseId === undefined ? [] : [{ warehouseId: input.extraWarehouseId, quantity: input.extraQuantity ?? 0, reservedQuantity: 0, isPrimary: false }]),
        ],
      },
    },
  });
  return created.id;
}

async function manufacturer(tx: Prisma.TransactionClient, name: string, status: RecordStatus = RecordStatus.ACTIVE): Promise<number> {
  const created = await tx.manufacturer.create({ data: { name, status } });
  return created.id;
}

async function warehouse(tx: Prisma.TransactionClient, name: string, address: string): Promise<number> {
  const created = await tx.warehouse.create({ data: { name, address } });
  return created.id;
}

interface AccountSeed {
  readonly kind: 'pharmacy' | 'driver';
  readonly name: string;
  readonly mobile: string;
  readonly passwordHash: string;
  readonly licenseHolderName?: string;
  readonly governorateId?: number;
  readonly areaId?: number;
  readonly addressDetail?: string;
  readonly status?: AccountStatus;
}

async function ensureLocations(tx: Prisma.TransactionClient): Promise<{ readonly governorateId: number; readonly areas: Readonly<Record<string, number>> }> {
  for (const name of SYRIAN_GOVERNORATES) {
    await tx.governorate.upsert({ where: { name }, create: { name }, update: {} });
  }
  const damascus = await tx.governorate.findUniqueOrThrow({ where: { name: DAMASCUS_GOVERNORATE_NAME } });
  const areas: Record<string, number> = {};
  for (const name of DAMASCUS_AREAS) {
    const area = await tx.area.upsert({
      where: { governorateId_name: { governorateId: damascus.id, name } },
      create: { governorateId: damascus.id, name },
      update: {},
    });
    areas[name] = area.id;
  }
  return { governorateId: damascus.id, areas };
}

async function account(tx: Prisma.TransactionClient, input: AccountSeed): Promise<number> {
  const status = input.status ?? AccountStatus.ACTIVE;
  if (input.kind === 'pharmacy') {
    if (input.governorateId === undefined || input.areaId === undefined || input.addressDetail === undefined) {
      throw new Error('Pharmacy seed is missing its location');
    }
    const pharmacy = await tx.pharmacy.create({
      data: {
        name: input.name,
        licenseHolderName: input.licenseHolderName ?? input.name,
        mobileNumber: input.mobile,
        governorateId: input.governorateId,
        areaId: input.areaId,
        addressDetail: input.addressDetail,
        status,
      },
    });
    await tx.user.create({ data: { role: AccountRole.PHARMACY, mobileNumber: input.mobile, passwordHash: input.passwordHash, status, pharmacyId: pharmacy.id } });
    return pharmacy.id;
  }
  const driver = await tx.driver.create({ data: { name: input.name, mobileNumber: input.mobile, status } });
  await tx.user.create({ data: { role: AccountRole.DRIVER, mobileNumber: input.mobile, passwordHash: input.passwordHash, status, driverId: driver.id } });
  return driver.id;
}

function daysFromToday(days: number): Date {
  const date = new Date();
  date.setHours(9, 0, 0, 0);
  date.setDate(date.getDate() + days);
  return date;
}

function hashPassword(password: string): Promise<string> {
  const salt = randomBytes(16);
  return new Promise((resolve, reject) => {
    scrypt(password, salt, 32, { N: 16384, r: 8, p: 1 }, (error, derived) => {
      if (error) {
        reject(error);
        return;
      }
      resolve(['scrypt', '16384', '8', '1', salt.toString('base64url'), derived.toString('base64url')].join(':'));
    });
  });
}

void main();
