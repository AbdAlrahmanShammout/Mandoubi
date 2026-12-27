import type {
  AdminUser,
  ExchangeRateRecord,
  OrderMinimumRecord,
  ProductCategory,
  ManufacturerRecord,
  NotificationListQuery,
  NotificationRecord,
  DebtReport,
  DriverPosition,
  DriverListQuery,
  DriverRecord,
  AreaRecord,
  CreateDriverInput,
  CreatePharmacyInput,
  UpdateDriverInput,
  UpdatePharmacyInput,
  GovernorateRecord,
  PharmacyAccountStatus,
  PharmacyListQuery,
  PharmacyRecord,
  DriverReportRow,
  DriverSettlementInput,
  DriverSettlementRecord,
  ApproveInvoiceInput,
  InvoiceRecord,
  OrderRecord,
  OrderListQuery,
  PageResult,
  PaymentRecord,
  PharmacyStatement,
  ProductListQuery,
  NamedListQuery,
  ReceiptInput,
  SalesReport,
  SalesReportQuery,
  ProductRecord,
  ProductReport,
  RejectInvoiceInput,
  RejectionReasonRecord,
  UpdateInvoiceItemInput,
  ProductStockInput,
  ProductWriteInput,
  SignInResponse,
  WarehouseProductRecord,
  WarehouseRecord,
} from '@/api/api-types';
import { AdminApiError } from '@/api/admin-api-error';
import type { FieldError } from '@/api/api-types';
import { clearSession, readAccessToken, readRefreshToken, saveSession } from '@/api/session-store';

const API_BASE_URL = import.meta.env.VITE_ADMIN_API_BASE_URL ?? '';

type UnauthorizedHandler = () => void;

let onUnauthorized: UnauthorizedHandler = () => undefined;

/**
 * Registers the handler that returns the administrator to sign-in.
 */
export function setUnauthorizedHandler(handler: UnauthorizedHandler): void {
  onUnauthorized = handler;
}

/**
 * Exchanges the administrator mobile number and password for an access token and a refresh token.
 */
export function signInAdmin(mobileNumber: string, password: string): Promise<SignInResponse> {
  return request<SignInResponse>('/admin/auth/sign-in', {
    method: 'POST',
    body: { mobileNumber, password },
    authenticated: false,
  });
}

/**
 * Reads the signed-in administrator. The response has no name and no password.
 */
export function getCurrentAdmin(): Promise<AdminUser> {
  return request<AdminUser>('/admin/auth/me');
}

/**
 * Revokes this browser's refresh token, then drops the stored session.
 */
export async function signOutAdmin(): Promise<void> {
  const refreshToken = readRefreshToken();
  if (!refreshToken) {
    clearSession();
    return;
  }
  try {
    await request<unknown>('/admin/auth/sign-out', {
      method: 'POST',
      body: { refreshToken },
      authenticated: false,
    });
  } catch (error) {
    if (error instanceof AdminApiError && error.statusCode !== 401) {
      clearSession();
      throw error;
    }
  }
  clearSession();
}

const FULL_PAGE_LIMIT = 100;

export function searchManufacturers(query: NamedListQuery): Promise<PageResult<ManufacturerRecord>> {
  return request<PageResult<ManufacturerRecord>>(`/admin/manufacturers${toQuery(query)}`);
}

export function listManufacturers(): Promise<ManufacturerRecord[]> {
  return collectPages((offset) => searchManufacturers({ limit: FULL_PAGE_LIMIT, offset }));
}

export function getManufacturer(id: number): Promise<ManufacturerRecord> {
  return request<ManufacturerRecord>(`/admin/manufacturers/${id}`);
}

export function createManufacturer(name: string): Promise<ManufacturerRecord> {
  return request<ManufacturerRecord>('/admin/manufacturers', { method: 'POST', body: { name } });
}

export function renameManufacturer(id: number, name: string): Promise<ManufacturerRecord> {
  return request<ManufacturerRecord>(`/admin/manufacturers/${id}`, { method: 'PATCH', body: { name } });
}

export function updateManufacturerStatus(id: number, status: 'ACTIVE' | 'DISABLED'): Promise<ManufacturerRecord> {
  return request<ManufacturerRecord>(`/admin/manufacturers/${id}/status`, { method: 'PATCH', body: { status } });
}

/**
 * Deletes a manufacturer that has no products.
 */
export function deleteManufacturer(id: number): Promise<void> {
  return request<void>(`/admin/manufacturers/${id}`, { method: 'DELETE' });
}

export function searchWarehouses(query: NamedListQuery): Promise<PageResult<WarehouseRecord>> {
  return request<PageResult<WarehouseRecord>>(`/admin/warehouses${toQuery(query)}`);
}

export function listWarehouses(): Promise<WarehouseRecord[]> {
  return collectPages((offset) => searchWarehouses({ limit: FULL_PAGE_LIMIT, offset }));
}

export function getWarehouse(id: number): Promise<WarehouseRecord> {
  return request<WarehouseRecord>(`/admin/warehouses/${id}`);
}

export function listWarehouseProducts(id: number): Promise<WarehouseProductRecord[]> {
  return request<WarehouseProductRecord[]>(`/admin/warehouses/${id}/products`);
}

export function createWarehouse(input: { readonly name: string; readonly address: string }): Promise<WarehouseRecord> {
  return request<WarehouseRecord>('/admin/warehouses', { method: 'POST', body: input });
}

export function updateWarehouse(id: number, input: { readonly name: string; readonly address: string }): Promise<WarehouseRecord> {
  return request<WarehouseRecord>(`/admin/warehouses/${id}`, { method: 'PATCH', body: input });
}

/**
 * Deletes a warehouse that has no stored products and no invoice lines.
 */
export function deleteWarehouse(id: number): Promise<void> {
  return request<void>(`/admin/warehouses/${id}`, { method: 'DELETE' });
}

/**
 * Lists every administrator who can sign in to this dashboard.
 */
export function listAdmins(): Promise<AdminUser[]> {
  return request<AdminUser[]>('/admin/admins');
}

/**
 * Opens another administrator sign-in.
 */
export function createAdminAccount(input: { readonly mobileNumber: string; readonly password: string }): Promise<AdminUser> {
  return request<AdminUser>('/admin/admins', { method: 'POST', body: input });
}

/**
 * Enables or disables an administrator other than the signed-in account.
 */
export function updateAdminStatus(id: number, status: 'ACTIVE' | 'DISABLED'): Promise<AdminUser> {
  return request<AdminUser>(`/admin/admins/${id}/status`, { method: 'PATCH', body: { status } });
}

export function searchProducts(query: ProductListQuery): Promise<PageResult<ProductRecord>> {
  return request<PageResult<ProductRecord>>(`/admin/products${toQuery(query)}`);
}

export function listProducts(): Promise<ProductRecord[]> {
  return collectPages((offset) => searchProducts({ limit: FULL_PAGE_LIMIT, offset }));
}

const PRODUCT_ID_LOOKUP_LIMIT = 500;

/**
 * Loads the given products in one request. Callers use this for the lines on an order.
 */
export async function listProductsByIds(ids: readonly number[]): Promise<ProductRecord[]> {
  if (ids.length === 0) {
    return [];
  }
  const pages: Promise<ProductRecord[]>[] = [];
  for (let index = 0; index < ids.length; index += PRODUCT_ID_LOOKUP_LIMIT) {
    const slice = ids.slice(index, index + PRODUCT_ID_LOOKUP_LIMIT);
    pages.push(request<ProductRecord[]>('/admin/products/by-ids', { method: 'POST', body: { ids: slice } }));
  }
  const rows = await Promise.all(pages);
  return rows.flat();
}

export function getProduct(id: number): Promise<ProductRecord> {
  return request<ProductRecord>(`/admin/products/${id}`);
}

export function createProduct(input: ProductWriteInput): Promise<ProductRecord> {
  return request<ProductRecord>('/admin/products', { method: 'POST', body: input });
}

export function updateProduct(id: number, input: Partial<ProductWriteInput>): Promise<ProductRecord> {
  return request<ProductRecord>(`/admin/products/${id}`, { method: 'PATCH', body: input });
}

/**
 * Uploads or replaces the product image. The server stores the file in Amazon S3.
 */
export function uploadProductImage(id: number, image: File): Promise<ProductRecord> {
  const body = new FormData();
  body.append('image', image);
  return request<ProductRecord>(`/admin/products/${id}/image`, { method: 'PUT', body });
}

/**
 * Removes the stored product image. The product itself stays in the catalog.
 */
export function deleteProductImage(id: number): Promise<ProductRecord> {
  return request<ProductRecord>(`/admin/products/${id}/image`, { method: 'DELETE' });
}

export function replaceProductStocks(id: number, stocks: readonly ProductStockInput[]): Promise<ProductRecord> {
  return request<ProductRecord>(`/admin/products/${id}/stocks`, { method: 'PUT', body: { stocks } });
}

/**
 * Deletes a product that has never appeared on an invoice.
 */
export function deleteProduct(id: number): Promise<void> {
  return request<void>(`/admin/products/${id}`, { method: 'DELETE' });
}

export function getExchangeRate(): Promise<ExchangeRateRecord> {
  return request<ExchangeRateRecord>('/admin/exchange-rate');
}

export function replaceExchangeRate(usdToSyp: string): Promise<ExchangeRateRecord> {
  return request<ExchangeRateRecord>('/admin/exchange-rate', { method: 'PUT', body: { usdToSyp } });
}

export function getOrderMinimum(): Promise<OrderMinimumRecord> {
  return request<OrderMinimumRecord>('/admin/order-minimum');
}

export function replaceOrderMinimum(input: {
  readonly items: readonly { readonly category: ProductCategory; readonly minimumSyp: string; readonly minimumUsd: string }[];
}): Promise<OrderMinimumRecord> {
  return request<OrderMinimumRecord>('/admin/order-minimum', { method: 'PUT', body: input });
}

export function searchNotifications(query: NotificationListQuery): Promise<PageResult<NotificationRecord>> {
  return request<PageResult<NotificationRecord>>(`/admin/notifications${toQuery(query)}`);
}

export function countUnreadNotifications(): Promise<{ readonly count: number }> {
  return request<{ readonly count: number }>('/admin/notifications/unread-count');
}

export function markNotificationRead(id: number): Promise<NotificationRecord> {
  return request<NotificationRecord>(`/admin/notifications/${id}/read`, { method: 'POST' });
}

export function markAllNotificationsRead(): Promise<{ readonly updated: number }> {
  return request<{ readonly updated: number }>('/admin/notifications/read', { method: 'POST' });
}

export function searchOrders(query: OrderListQuery): Promise<PageResult<OrderRecord>> {
  return request<PageResult<OrderRecord>>(`/admin/orders${toQuery(query)}`);
}

export function listOrders(): Promise<OrderRecord[]> {
  return collectPages((offset) => searchOrders({ limit: FULL_PAGE_LIMIT, offset }));
}

/**
 * Opens one submitted order and the invoices created from it.
 */
export function getOrder(id: number): Promise<OrderRecord> {
  return request<OrderRecord>(`/admin/orders/${id}`);
}

/**
 * Opens one invoice and the prices captured when the pharmacy submitted it.
 */
export function getInvoice(id: number): Promise<InvoiceRecord> {
  return request<InvoiceRecord>(`/admin/invoices/${id}`);
}

/**
 * Changes the paid quantity on one pending invoice line.
 */
export function updateInvoiceItem(invoiceId: number, itemId: number, input: UpdateInvoiceItemInput): Promise<InvoiceRecord> {
  return request<InvoiceRecord>(`/admin/invoices/${invoiceId}/items/${itemId}`, { method: 'PATCH', body: input });
}

/**
 * Removes one line from a pending invoice.
 */
export function removeInvoiceItem(invoiceId: number, itemId: number): Promise<InvoiceRecord> {
  return request<InvoiceRecord>(`/admin/invoices/${invoiceId}/items/${itemId}`, { method: 'DELETE' });
}

/**
 * Approves one pending invoice. Stock was reserved when the pharmacy submitted the order.
 */
export function approveInvoice(id: number, input: ApproveInvoiceInput = {}): Promise<InvoiceRecord> {
  return request<InvoiceRecord>(`/admin/invoices/${id}/approve`, { method: 'POST', body: input });
}

/**
 * Rejects one pending invoice. A managed reason and a note are both optional.
 */
export function rejectInvoice(id: number, input: RejectInvoiceInput): Promise<InvoiceRecord> {
  return request<InvoiceRecord>(`/admin/invoices/${id}/reject`, { method: 'POST', body: input });
}

/**
 * Lists managed rejection reasons, including inactive ones.
 */
export function listRejectionReasons(): Promise<RejectionReasonRecord[]> {
  return request<RejectionReasonRecord[]>('/admin/rejection-reasons');
}

/**
 * Assigns a ready order, or sends an incomplete order out again.
 * Calls the admin deliveries controller.
 */
export function assignDelivery(orderId: number, driverId: number): Promise<unknown> {
  return request<unknown>('/admin/deliveries', { method: 'POST', body: { orderId, driverId } });
}

/**
 * Returns one unpaid or undelivered invoice to the warehouse stored on it.
 * Calls the admin returns controller.
 */
export function returnInvoice(invoiceId: number): Promise<{ readonly invoiceId: number; readonly status: string }> {
  return request<{ readonly invoiceId: number; readonly status: string }>('/admin/returns', { method: 'POST', body: { invoiceId } });
}

/**
 * Searches pharmacies by name, mobile number, address, or id.
 */
export function searchPharmacies(query: PharmacyListQuery): Promise<PageResult<PharmacyRecord>> {
  return request<PageResult<PharmacyRecord>>(`/admin/pharmacies${toQuery(query)}`);
}

/**
 * Opens an active pharmacy account from the dashboard.
 */
export function createPharmacy(input: CreatePharmacyInput): Promise<PharmacyRecord> {
  return request<PharmacyRecord>('/admin/pharmacies', { method: 'POST', body: input });
}

/**
 * Reads one pharmacy profile.
 */
export function getPharmacy(id: number): Promise<PharmacyRecord> {
  return request<PharmacyRecord>(`/admin/pharmacies/${id}`);
}

/**
 * Replaces a pharmacy profile. Omit the password to keep the current one.
 */
export function updatePharmacy(id: number, input: UpdatePharmacyInput): Promise<PharmacyRecord> {
  return request<PharmacyRecord>(`/admin/pharmacies/${id}`, { method: 'PATCH', body: input });
}

/**
 * Approves or rejects a pending pharmacy application.
 */
export function reviewPharmacy(id: number, input: { readonly decision: 'APPROVE' | 'REJECT'; readonly reason?: string }): Promise<PharmacyRecord> {
  return request<PharmacyRecord>(`/admin/pharmacies/${id}/review`, { method: 'POST', body: input });
}

/**
 * Enables or disables a pharmacy that has already been approved.
 */
export function updatePharmacyStatus(id: number, status: Extract<PharmacyAccountStatus, 'ACTIVE' | 'DISABLED'>): Promise<PharmacyRecord> {
  return request<PharmacyRecord>(`/admin/pharmacies/${id}/status`, { method: 'PATCH', body: { status } });
}

/**
 * Lists governorates for settings and pharmacy forms.
 */
export function listGovernorates(): Promise<GovernorateRecord[]> {
  return request<GovernorateRecord[]>('/admin/governorates');
}

/**
 * Opens a governorate.
 */
export function createGovernorate(name: string): Promise<GovernorateRecord> {
  return request<GovernorateRecord>('/admin/governorates', { method: 'POST', body: { name } });
}

/**
 * Renames a governorate.
 */
export function renameGovernorate(id: number, name: string): Promise<GovernorateRecord> {
  return request<GovernorateRecord>(`/admin/governorates/${id}`, { method: 'PATCH', body: { name } });
}

/**
 * Deletes a governorate, moving pharmacies when the replacement is required.
 */
export function deleteGovernorate(id: number, replacement?: { readonly replacementGovernorateId: number; readonly replacementAreaId: number }): Promise<void> {
  return request<void>(`/admin/governorates/${id}/deletion`, { method: 'POST', body: replacement ?? {} });
}

/**
 * Lists every area, or the areas of one governorate.
 */
export function listAreas(governorateId?: number): Promise<AreaRecord[]> {
  const path = governorateId === undefined ? '/admin/areas' : `/admin/governorates/${governorateId}/areas`;
  return request<AreaRecord[]>(path);
}

/**
 * Opens an area under a governorate.
 */
export function createArea(governorateId: number, name: string): Promise<AreaRecord> {
  return request<AreaRecord>(`/admin/governorates/${governorateId}/areas`, { method: 'POST', body: { name } });
}

/**
 * Renames an area.
 */
export function renameArea(id: number, name: string): Promise<AreaRecord> {
  return request<AreaRecord>(`/admin/areas/${id}`, { method: 'PATCH', body: { name } });
}

/**
 * Deletes an area, moving pharmacies when the replacement is required.
 */
export function deleteArea(id: number, replacementAreaId?: number): Promise<void> {
  return request<void>(`/admin/areas/${id}/deletion`, { method: 'POST', body: replacementAreaId === undefined ? {} : { replacementAreaId } });
}

/**
 * Searches drivers by name, mobile number, or id.
 */
export function searchDrivers(query: DriverListQuery): Promise<PageResult<DriverRecord>> {
  return request<PageResult<DriverRecord>>(`/admin/drivers${toQuery(query)}`);
}

/**
 * Opens an active driver account from the dashboard.
 */
export function createDriver(input: CreateDriverInput): Promise<DriverRecord> {
  return request<DriverRecord>('/admin/drivers', { method: 'POST', body: input });
}

/**
 * Replaces a driver profile. Omit the password to keep the current one.
 */
export function updateDriver(id: number, input: UpdateDriverInput): Promise<DriverRecord> {
  return request<DriverRecord>(`/admin/drivers/${id}`, { method: 'PATCH', body: input });
}

/**
 * Enables or disables a driver and the sign-in that belongs to it.
 */
export function updateDriverStatus(id: number, status: DriverRecord['status']): Promise<DriverRecord> {
  return request<DriverRecord>(`/admin/drivers/${id}/status`, { method: 'PATCH', body: { status } });
}

/**
 * Reads one driver profile.
 */
export function getDriver(id: number): Promise<DriverRecord> {
  return request<DriverRecord>(`/admin/drivers/${id}`);
}

/**
 * Reads a pharmacy statement and the invoices a receipt can cover.
 * Calls the admin pharmacy statement controller.
 */
export function getPharmacyStatement(pharmacyId: number): Promise<PharmacyStatement> {
  return request<PharmacyStatement>(`/admin/pharmacies/${pharmacyId}/statement`);
}

/**
 * Records a receipt that must equal the full total of the selected invoices.
 * Calls the admin receipts controller.
 */
export function recordReceipt(input: ReceiptInput): Promise<PaymentRecord> {
  return request<PaymentRecord>('/admin/receipts', { method: 'POST', body: input });
}

/**
 * Reads assignment counts and the collections a driver still holds.
 * Calls the admin driver settlement controller.
 */
export function getDriverPosition(driverId: number): Promise<DriverPosition> {
  return request<DriverPosition>(`/admin/drivers/${driverId}/settlement`);
}

/**
 * Records a handover of whole driver collections.
 * Calls the admin driver settlement controller.
 */
export function recordDriverSettlement(input: DriverSettlementInput): Promise<DriverSettlementRecord> {
  return request<DriverSettlementRecord>('/admin/driver-settlements', { method: 'POST', body: input });
}

/**
 * Reads delivered sales for a period, grouped by the currency stored on the invoice.
 * Calls the admin reports controller.
 */
export function getSalesReport(query: SalesReportQuery): Promise<SalesReport> {
  return request<SalesReport>(`/admin/reports/sales${toQuery(query)}`);
}

/**
 * Reads seller ranks for a period and the current warehouse quantities.
 * Calls the admin reports controller.
 */
export function getProductReport(from: string, to: string): Promise<ProductReport> {
  return request<ProductReport>(`/admin/reports/products${toQuery({ from, to })}`);
}

/**
 * Reads current pharmacy balances and the payments recorded in a period.
 * Calls the admin reports controller.
 */
export function getDebtReport(from: string, to: string): Promise<DebtReport> {
  return request<DebtReport>(`/admin/reports/debts${toQuery({ from, to })}`);
}

/**
 * Reads delivery counts and held money for every driver.
 * Calls the admin reports controller.
 */
export function getDriverReport(): Promise<DriverReportRow[]> {
  return request<DriverReportRow[]>('/admin/reports/drivers');
}

interface RequestOptions {
  readonly method?: string;
  readonly body?: unknown;
  readonly authenticated?: boolean;
  readonly retried?: boolean;
}

let refreshing: Promise<string | null> | null = null;

async function request<TResponse>(path: string, options: RequestOptions = {}): Promise<TResponse> {
  const headers = new Headers({ Accept: 'application/json' });
  if (options.body !== undefined && !(options.body instanceof FormData)) {
    headers.set('Content-Type', 'application/json');
  }
  const authenticated = options.authenticated !== false;
  if (authenticated) {
    const accessToken = await readUsableAccessToken(options.retried === true);
    headers.set('Authorization', `Bearer ${accessToken}`);
  }
  let response: Response;
  try {
    response = await fetch(`${API_BASE_URL}${path}`, {
      method: options.method ?? 'GET',
      headers,
      body: readRequestBody(options.body),
    });
  } catch {
    throw new AdminApiError(0, 'NETWORK', 'The admin API could not be reached');
  }
  if (response.status === 401 && authenticated && options.retried !== true) {
    const renewed = await refreshAccessToken();
    if (renewed) {
      return request<TResponse>(path, { ...options, retried: true });
    }
    if (!readRefreshToken()) {
      onUnauthorized();
    }
  }
  if (!response.ok) {
    throw await readError(response);
  }
  if (response.status === 204) {
    return undefined as TResponse;
  }
  return (await response.json()) as TResponse;
}

/**
 * Returns a live access token, refreshing it when the stored one has expired.
 */
async function readUsableAccessToken(retried: boolean): Promise<string> {
  const current = readAccessToken();
  if (current) {
    return current;
  }
  if (!retried) {
    const renewed = await refreshAccessToken();
    if (renewed) {
      return renewed;
    }
  }
  if (!readRefreshToken()) {
    clearSession();
    onUnauthorized();
    throw new AdminApiError(401, 'UNAUTHORIZED', 'The session has ended');
  }
  throw new AdminApiError(0, 'NETWORK', 'The admin API could not be reached');
}

/**
 * One refresh serves every request that failed while it was running.
 */
function refreshAccessToken(): Promise<string | null> {
  if (refreshing) {
    return refreshing;
  }
  refreshing = exchangeRefreshToken().finally(() => {
    refreshing = null;
  });
  return refreshing;
}

async function exchangeRefreshToken(): Promise<string | null> {
  const refreshToken = readRefreshToken();
  if (!refreshToken) {
    return null;
  }
  try {
    const session = await request<SignInResponse>('/admin/auth/refresh', {
      method: 'POST',
      body: { refreshToken },
      authenticated: false,
    });
    saveSession(session.accessToken, session.refreshToken, session.expiresIn);
    return session.accessToken;
  } catch (error) {
    if (error instanceof AdminApiError && (error.statusCode === 401 || error.statusCode === 400)) {
      clearSession();
    }
    return null;
  }
}

async function readError(response: Response): Promise<AdminApiError> {
  try {
    const body: unknown = await response.json();
    if (isErrorBody(body)) {
      return new AdminApiError(body.statusCode ?? response.status, body.code ?? 'REQUEST_FAILED', body.message ?? '', body.validationErrorObjects ?? []);
    }
  } catch {
    return new AdminApiError(response.status, 'REQUEST_FAILED', '');
  }
  return new AdminApiError(response.status, 'REQUEST_FAILED', '');
}

async function collectPages<T>(loadPage: (offset: number) => Promise<PageResult<T>>): Promise<T[]> {
  const collected: T[] = [];
  let offset = 0;
  let total = 0;
  do {
    const page = await loadPage(offset);
    collected.push(...page.items);
    total = page.total;
    offset += page.items.length;
    if (page.items.length === 0) {
      break;
    }
  } while (offset < total);
  return collected;
}

function readRequestBody(body: unknown): BodyInit | undefined {
  if (body === undefined) {
    return undefined;
  }
  if (body instanceof FormData) {
    return body;
  }
  return JSON.stringify(body);
}

function toQuery(params: object): string {
  const search = new URLSearchParams();
  Object.entries(params).forEach(([key, value]) => {
    if (typeof value === 'string' && value.length > 0) {
      search.set(key, value);
    }
    if (typeof value === 'number') {
      search.set(key, String(value));
    }
    if (value === true) {
      search.set(key, 'true');
    }
  });
  const query = search.toString();
  return query.length === 0 ? '' : `?${query}`;
}

function isErrorBody(value: unknown): value is { message?: string; code?: string; statusCode?: number; validationErrorObjects?: FieldError[] } {
  return typeof value === 'object' && value !== null;
}
