import { existsSync, readFileSync } from 'node:fs';
import path from 'node:path';
import { PrismaClient, ProductCategory, type Prisma } from '@prisma/client';

/**
 * Imports the merged pharmacy catalog CSV.
 *
 * Column map:
 * - الاسم الكامل → product name
 * - التركيب → active ingredient (empty becomes "غير محدد")
 * - بار كود → barcode. Empty values become 000-{MatID}, or 000-L{line} when MatID is empty.
 *   The barcode column is unique, so a repeated barcode gets -2, -3, and so on.
 * - نوع الغرض → category
 * - السعر للصيدلي الجديد → pharmacy price in Syrian pounds
 * - السعر للعموم الجديد → consumer price in Syrian pounds (empty becomes 0.00)
 * - الشركة المصنعة / المعمل → manufacturer (empty becomes "غير محدد")
 *
 * Order limits are fixed: minimum 1, maximum 20, low-quantity alert 5.
 * Each product gets one primary stock row. The quantity defaults to 0 because this file has no quantity column.
 *
 * Run from the backend directory. Point DATABASE_URL at the target database to reuse the same file:
 *
 *   DATABASE_URL="postgresql://user@localhost:5432/other_db" npm run import:catalog -- --file "/path/to.csv"
 *   npm run import:catalog -- --dry-run
 *   npm run import:catalog -- --warehouse "مستودع حمص الرئيسي" --create-warehouse
 */

const MINIMUM_ORDER_QUANTITY = 1;
const MAXIMUM_ORDER_QUANTITY = 20;
const LOW_QUANTITY_THRESHOLD = 5;
const DEFAULT_STOCK_QUANTITY = 0;
const DEFAULT_WAREHOUSE_NAME = 'مستودع حمص الرئيسي';
const DEFAULT_WAREHOUSE_ADDRESS = 'المستودع الرئيسي';
const MISSING_TEXT = 'غير محدد';
const EMPTY_BARCODE_PREFIX = '000';
const INSERT_BATCH_SIZE = 500;
const LOOKUP_BATCH_SIZE = 2000;
const MONEY_PATTERN = /^(?:0|[1-9]\d*)(?:\.\d{1,2})?$/;
const COLUMN_CATEGORY = 'نوع الغرض';
const COLUMN_MANUFACTURER = 'الشركة المصنعة / المعمل';
const COLUMN_MATERIAL_ID = 'MatID';
const COLUMN_BARCODE = 'بار كود';
const COLUMN_NAME = 'الاسم الكامل';
const COLUMN_INGREDIENT = 'التركيب';
const COLUMN_PHARMACY_PRICE = 'السعر للصيدلي الجديد';
const COLUMN_CONSUMER_PRICE = 'السعر للعموم الجديد';

const CATEGORY_BY_LABEL: Readonly<Record<string, ProductCategory>> = {
  'ادوية وطنية': ProductCategory.NATIONAL_MEDICINE,
  'أدوية وطنية': ProductCategory.NATIONAL_MEDICINE,
  'ادوية اجنبية': ProductCategory.FOREIGN_MEDICINE,
  'أدوية أجنبية': ProductCategory.FOREIGN_MEDICINE,
  'ادوية أجنبية': ProductCategory.FOREIGN_MEDICINE,
  'اكسسورات': ProductCategory.ACCESSORY,
  'اكسسوارات': ProductCategory.ACCESSORY,
  'إكسسوارات': ProductCategory.ACCESSORY,
};

interface ImportOptions {
  readonly filePath: string;
  readonly warehouseName: string;
  readonly warehouseAddress: string;
  readonly createWarehouse: boolean;
  readonly stockQuantity: number;
  readonly dryRun: boolean;
}

interface SourceRow {
  readonly lineNumber: number;
  readonly name: string;
  readonly activeIngredient: string;
  readonly rawBarcode: string;
  readonly materialId: string;
  readonly manufacturerName: string;
  readonly pharmacyPriceSyp: string;
  readonly consumerPriceSyp: string;
  readonly category: ProductCategory;
  readonly usedPlaceholderBarcode: boolean;
  readonly filledIngredient: boolean;
  readonly filledConsumerPrice: boolean;
  readonly filledManufacturer: boolean;
}

interface CatalogProduct extends SourceRow {
  readonly barcode: string;
}

interface ImportReport {
  readonly rows: number;
  readonly manufacturers: number;
  readonly placeholderBarcodes: number;
  readonly disambiguatedBarcodes: number;
  readonly filledIngredients: number;
  readonly filledConsumerPrices: number;
  readonly filledManufacturers: number;
  readonly productsInserted: number;
  readonly productsAlreadyPresent: number;
  readonly stocksInserted: number;
  readonly warehouseName: string;
}

/**
 * Loads DATABASE_URL from backend/.env when the shell did not set it.
 */
function loadDatabaseUrl(backendRoot: string): void {
  if ((process.env.DATABASE_URL ?? '').length > 0) {
    return;
  }
  const envPath = path.join(backendRoot, '.env');
  if (!existsSync(envPath)) {
    throw new Error(`DATABASE_URL is missing and ${envPath} was not found`);
  }
  const databaseUrl = readDatabaseUrl(readFileSync(envPath, 'utf8'));
  if (databaseUrl === null) {
    throw new Error(`DATABASE_URL is missing from ${envPath}`);
  }
  process.env.DATABASE_URL = databaseUrl;
}

/**
 * Reads the database URL line from an env file.
 */
function readDatabaseUrl(contents: string): string | null {
  for (const line of contents.split('\n')) {
    const trimmed = line.trim();
    if (!trimmed.startsWith('DATABASE_URL=')) {
      continue;
    }
    return trimmed.slice('DATABASE_URL='.length).replace(/^["']|["']$/g, '');
  }
  return null;
}

/**
 * Finds the backend folder whether the command starts there or at the repo root.
 */
function resolveBackendRoot(): string {
  const cwd = process.cwd();
  if (existsSync(path.join(cwd, 'prisma', 'schema.prisma'))) {
    return cwd;
  }
  const nested = path.join(cwd, 'backend');
  if (existsSync(path.join(nested, 'prisma', 'schema.prisma'))) {
    return nested;
  }
  throw new Error('Run this script from the backend directory or the repository root');
}

/**
 * Reads CLI flags. A second database only needs a different DATABASE_URL.
 */
function parseOptions(backendRoot: string, argv: readonly string[]): ImportOptions {
  const values = readFlags(argv);
  const filePath = values.file ?? path.join(backendRoot, '..', 'data', 'دمج_أسعار_المعامل_وكميات_صيدلية_كنانة_النحاس_النهائي-v6.csv');
  const stockQuantity = Number(values.stock ?? String(DEFAULT_STOCK_QUANTITY));
  if (!Number.isInteger(stockQuantity) || stockQuantity < 0) {
    throw new Error('--stock must be a whole number of 0 or more');
  }
  return {
    filePath,
    warehouseName: values.warehouse ?? DEFAULT_WAREHOUSE_NAME,
    warehouseAddress: values['warehouse-address'] ?? DEFAULT_WAREHOUSE_ADDRESS,
    createWarehouse: values['create-warehouse'] === 'true',
    stockQuantity,
    dryRun: values['dry-run'] === 'true',
  };
}

/**
 * Collects --key value and bare --flag pairs.
 */
function readFlags(argv: readonly string[]): Readonly<Record<string, string>> {
  const values: Record<string, string> = {};
  for (let index = 0; index < argv.length; index += 1) {
    const token = argv[index] ?? '';
    if (!token.startsWith('--')) {
      continue;
    }
    const key = token.slice(2);
    const next = argv[index + 1];
    if (next === undefined || next.startsWith('--')) {
      values[key] = 'true';
      continue;
    }
    values[key] = next;
    index += 1;
  }
  return values;
}

/**
 * Parses a CSV file, including quoted commas.
 */
function parseCsv(contents: string): string[][] {
  const rows: string[][] = [];
  let row: string[] = [];
  let field = '';
  let inQuotes = false;
  const text = contents.replace(/^\uFEFF/, '');
  for (let index = 0; index < text.length; index += 1) {
    const char = text[index] ?? '';
    if (inQuotes) {
      if (char === '"') {
        if (text[index + 1] === '"') {
          field += '"';
          index += 1;
        } else {
          inQuotes = false;
        }
      } else {
        field += char;
      }
      continue;
    }
    if (char === '"') {
      inQuotes = true;
      continue;
    }
    if (char === ',') {
      row.push(field);
      field = '';
      continue;
    }
    if (char === '\n') {
      row.push(field);
      rows.push(row);
      row = [];
      field = '';
      continue;
    }
    if (char !== '\r') {
      field += char;
    }
  }
  if (field.length > 0 || row.length > 0) {
    row.push(field);
    rows.push(row);
  }
  return rows.filter((cells) => cells.some((cell) => cell.trim().length > 0));
}

/**
 * Maps one CSV record onto catalog fields.
 */
function readSourceRow(header: ReadonlyMap<string, number>, cells: readonly string[], lineNumber: number): SourceRow {
  const readCell = (column: string): string => (cells[header.get(column) ?? -1] ?? '').trim();
  const categoryLabel = readCell(COLUMN_CATEGORY);
  const category = CATEGORY_BY_LABEL[categoryLabel];
  if (category === undefined) {
    throw new Error(`Line ${lineNumber}: unknown category "${categoryLabel}"`);
  }
  const name = readCell(COLUMN_NAME);
  if (name.length < 2) {
    throw new Error(`Line ${lineNumber}: product name is missing`);
  }
  const ingredient = readCell(COLUMN_INGREDIENT);
  const manufacturer = readCell(COLUMN_MANUFACTURER);
  const consumerPrice = readCell(COLUMN_CONSUMER_PRICE);
  return {
    lineNumber,
    name,
    activeIngredient: ingredient.length === 0 ? MISSING_TEXT : ingredient,
    rawBarcode: readCell(COLUMN_BARCODE),
    materialId: readCell(COLUMN_MATERIAL_ID),
    manufacturerName: manufacturer.length === 0 ? MISSING_TEXT : manufacturer,
    pharmacyPriceSyp: formatMoney(readCell(COLUMN_PHARMACY_PRICE), lineNumber, COLUMN_PHARMACY_PRICE),
    consumerPriceSyp: formatMoney(consumerPrice, lineNumber, COLUMN_CONSUMER_PRICE),
    category,
    usedPlaceholderBarcode: readCell(COLUMN_BARCODE).length === 0,
    filledIngredient: ingredient.length === 0,
    filledConsumerPrice: consumerPrice.length === 0,
    filledManufacturer: manufacturer.length === 0,
  };
}

/**
 * Normalizes a Syrian-pound amount. An empty cell becomes 0.00 so the catalog can display the product.
 */
function formatMoney(raw: string, lineNumber: number, column: string): string {
  if (raw.length === 0) {
    return '0.00';
  }
  const normalized = raw.replace(/,/g, '');
  if (!MONEY_PATTERN.test(normalized)) {
    throw new Error(`Line ${lineNumber}: ${column} has an invalid price "${raw}"`);
  }
  const [whole, fraction = ''] = normalized.split('.');
  return `${whole}.${fraction.padEnd(2, '0')}`;
}

/**
 * Builds a stable unique barcode. Empty barcodes stay recognizable because they start with 000.
 */
function assignBarcodes(rows: readonly SourceRow[]): CatalogProduct[] {
  const used = new Set<string>();
  return rows.map((row) => {
    const base = buildBarcodeBase(row);
    let barcode = base;
    let suffix = 2;
    while (used.has(barcode)) {
      barcode = `${base}-${suffix}`;
      suffix += 1;
    }
    used.add(barcode);
    return { ...row, barcode };
  });
}

/**
 * Chooses the barcode before duplicate suffixes are applied.
 */
function buildBarcodeBase(row: SourceRow): string {
  if (row.rawBarcode.length > 0) {
    return row.rawBarcode;
  }
  if (row.materialId.length > 0) {
    return `${EMPTY_BARCODE_PREFIX}-${row.materialId}`;
  }
  return `${EMPTY_BARCODE_PREFIX}-L${row.lineNumber}`;
}

/**
 * Reads and validates the whole catalog file.
 */
function readCatalog(filePath: string): CatalogProduct[] {
  if (!existsSync(filePath)) {
    throw new Error(`Catalog file was not found: ${filePath}`);
  }
  const table = parseCsv(readFileSync(filePath, 'utf8'));
  const headerCells = table[0];
  if (headerCells === undefined) {
    throw new Error('The catalog file is empty');
  }
  const header = new Map(headerCells.map((column, index) => [column.trim(), index]));
  assertColumns(header);
  const sources = table.slice(1).map((cells, index) => readSourceRow(header, cells, index + 2));
  return assignBarcodes(sources);
}

/**
 * Stops before import when a required column was renamed.
 */
function assertColumns(header: ReadonlyMap<string, number>): void {
  const required = [COLUMN_CATEGORY, COLUMN_MANUFACTURER, COLUMN_MATERIAL_ID, COLUMN_BARCODE, COLUMN_NAME, COLUMN_INGREDIENT, COLUMN_PHARMACY_PRICE, COLUMN_CONSUMER_PRICE];
  const missing = required.filter((column) => !header.has(column));
  if (missing.length > 0) {
    throw new Error(`Missing columns: ${missing.join(', ')}`);
  }
}

/**
 * Creates manufacturers that are not already stored, matched by exact name.
 */
async function ensureManufacturers(prisma: PrismaClient, names: readonly string[]): Promise<number> {
  const uniqueNames = [...new Set(names)];
  const existing = await prisma.manufacturer.findMany({
    where: { name: { in: uniqueNames } },
    select: { name: true },
  });
  const existingNames = new Set(existing.map((manufacturer) => manufacturer.name));
  const missing = uniqueNames.filter((name) => !existingNames.has(name));
  if (missing.length === 0) {
    return 0;
  }
  const created = await prisma.manufacturer.createMany({ data: missing.map((name) => ({ name })), skipDuplicates: true });
  return created.count;
}

/**
 * Loads manufacturer ids after the insert.
 */
async function loadManufacturerIds(prisma: PrismaClient, names: readonly string[]): Promise<ReadonlyMap<string, number>> {
  const manufacturers = await prisma.manufacturer.findMany({
    where: { name: { in: [...new Set(names)] } },
    select: { id: true, name: true },
  });
  return new Map(manufacturers.map((manufacturer) => [manufacturer.name, manufacturer.id]));
}

/**
 * Inserts products in batches and skips barcodes that already exist.
 */
async function insertProducts(prisma: PrismaClient, products: readonly CatalogProduct[], manufacturerIds: ReadonlyMap<string, number>): Promise<number> {
  const before = await prisma.product.count();
  for (const batch of chunkItems(products, INSERT_BATCH_SIZE)) {
    await prisma.product.createMany({ data: batch.map((product) => toProductData(product, manufacturerIds)), skipDuplicates: true });
  }
  const after = await prisma.product.count();
  return after - before;
}

/**
 * Maps one catalog row onto a product insert.
 */
function toProductData(product: CatalogProduct, manufacturerIds: ReadonlyMap<string, number>): Prisma.ProductCreateManyInput {
  const manufacturerId = manufacturerIds.get(product.manufacturerName);
  if (manufacturerId === undefined) {
    throw new Error(`Line ${product.lineNumber}: manufacturer "${product.manufacturerName}" was not saved`);
  }
  return {
    name: product.name,
    barcode: product.barcode,
    manufacturerId,
    activeIngredient: product.activeIngredient,
    minimumOrderQuantity: MINIMUM_ORDER_QUANTITY,
    maximumOrderQuantity: MAXIMUM_ORDER_QUANTITY,
    lowQuantityThreshold: LOW_QUANTITY_THRESHOLD,
    pharmacyPriceUsd: null,
    pharmacyPriceSyp: product.pharmacyPriceSyp,
    consumerPriceUsd: null,
    consumerPriceSyp: product.consumerPriceSyp,
    calculateSypFromRate: false,
    invoiceCurrency: 'SYP',
    category: product.category,
    offerActive: false,
  };
}

/**
 * Opens the target warehouse, creating it only when asked.
 */
async function resolveWarehouse(prisma: PrismaClient, options: ImportOptions): Promise<number> {
  const existing = await prisma.warehouse.findFirst({
    where: { name: options.warehouseName, deletedAt: null },
    select: { id: true },
  });
  if (existing) {
    return existing.id;
  }
  if (!options.createWarehouse) {
    throw new Error(`Warehouse "${options.warehouseName}" was not found. Pass --warehouse with an existing name, or add --create-warehouse.`);
  }
  const created = await prisma.warehouse.create({
    data: { name: options.warehouseName, address: options.warehouseAddress },
    select: { id: true },
  });
  return created.id;
}

/**
 * Adds a primary stock row for imported products that do not have one yet.
 */
async function insertMissingStocks(prisma: PrismaClient, products: readonly CatalogProduct[], warehouseId: number, quantity: number): Promise<number> {
  const productIds = await loadProductIds(prisma, products.map((product) => product.barcode));
  const stockedIds = await loadPrimaryStockIds(prisma, [...productIds.values()]);
  const missing = [...productIds.values()].filter((productId) => !stockedIds.has(productId));
  let inserted = 0;
  for (const batch of chunkItems(missing, INSERT_BATCH_SIZE)) {
    const created = await prisma.productStock.createMany({
      data: batch.map((productId) => ({ productId, warehouseId, quantity, reservedQuantity: 0, isPrimary: true })),
      skipDuplicates: true,
    });
    inserted += created.count;
  }
  return inserted;
}

/**
 * Loads product ids for the barcodes in this file.
 */
async function loadProductIds(prisma: PrismaClient, barcodes: readonly string[]): Promise<ReadonlyMap<string, number>> {
  const ids = new Map<string, number>();
  for (const batch of chunkItems(barcodes, LOOKUP_BATCH_SIZE)) {
    const found = await prisma.product.findMany({ where: { barcode: { in: batch } }, select: { id: true, barcode: true } });
    for (const product of found) {
      ids.set(product.barcode, product.id);
    }
  }
  return ids;
}

/**
 * Loads products that already have a primary warehouse row.
 */
async function loadPrimaryStockIds(prisma: PrismaClient, productIds: readonly number[]): Promise<ReadonlySet<number>> {
  const stocked = new Set<number>();
  for (const batch of chunkItems(productIds, LOOKUP_BATCH_SIZE)) {
    const stocks = await prisma.productStock.findMany({
      where: { isPrimary: true, productId: { in: batch } },
      select: { productId: true },
    });
    for (const stock of stocks) {
      stocked.add(stock.productId);
    }
  }
  return stocked;
}

/**
 * Splits a list into fixed-size batches.
 */
function chunkItems<T>(items: readonly T[], size: number): T[][] {
  const batches: T[][] = [];
  for (let index = 0; index < items.length; index += size) {
    batches.push(items.slice(index, index + size));
  }
  return batches;
}

/**
 * Imports the catalog, or prints the plan when --dry-run is set.
 */
async function importCatalog(prisma: PrismaClient, options: ImportOptions): Promise<ImportReport> {
  const products = readCatalog(options.filePath);
  const placeholderBarcodes = products.filter((product) => product.usedPlaceholderBarcode).length;
  const disambiguatedBarcodes = products.filter((product) => product.barcode !== buildBarcodeBase(product)).length;
  if (options.dryRun) {
    return buildReport(products, options.warehouseName, { manufacturers: 0, productsInserted: 0, stocksInserted: 0, placeholderBarcodes, disambiguatedBarcodes, dryRun: true });
  }
  const manufacturers = await ensureManufacturers(prisma, products.map((product) => product.manufacturerName));
  const manufacturerIds = await loadManufacturerIds(prisma, products.map((product) => product.manufacturerName));
  const productsInserted = await insertProducts(prisma, products, manufacturerIds);
  const warehouseId = await resolveWarehouse(prisma, options);
  const stocksInserted = await insertMissingStocks(prisma, products, warehouseId, options.stockQuantity);
  return buildReport(products, options.warehouseName, { manufacturers, productsInserted, stocksInserted, placeholderBarcodes, disambiguatedBarcodes, dryRun: false });
}

interface WriteCounts {
  readonly manufacturers: number;
  readonly productsInserted: number;
  readonly stocksInserted: number;
  readonly placeholderBarcodes: number;
  readonly disambiguatedBarcodes: number;
  readonly dryRun: boolean;
}

/**
 * Summarizes one import run.
 */
function buildReport(products: readonly CatalogProduct[], warehouseName: string, counts: WriteCounts): ImportReport {
  return {
    rows: products.length,
    manufacturers: counts.manufacturers,
    placeholderBarcodes: counts.placeholderBarcodes,
    disambiguatedBarcodes: counts.disambiguatedBarcodes,
    filledIngredients: products.filter((product) => product.filledIngredient).length,
    filledConsumerPrices: products.filter((product) => product.filledConsumerPrice).length,
    filledManufacturers: products.filter((product) => product.filledManufacturer).length,
    productsInserted: counts.productsInserted,
    productsAlreadyPresent: counts.dryRun ? 0 : products.length - counts.productsInserted,
    stocksInserted: counts.stocksInserted,
    warehouseName,
  };
}

/**
 * Prints the import result as one JSON object.
 */
function printReport(report: ImportReport, dryRun: boolean): void {
  console.log(JSON.stringify({ dryRun, ...report }, null, 2));
}

/**
 * Runs the catalog import.
 */
async function main(): Promise<void> {
  const backendRoot = resolveBackendRoot();
  const options = parseOptions(backendRoot, process.argv.slice(2));
  loadDatabaseUrl(backendRoot);
  const prisma = new PrismaClient();
  try {
    const report = await importCatalog(prisma, options);
    printReport(report, options.dryRun);
  } finally {
    await prisma.$disconnect();
  }
}

void main().catch((error: unknown) => {
  console.error(error);
  process.exitCode = 1;
});
