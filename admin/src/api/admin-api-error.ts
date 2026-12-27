import type { FieldError } from '@/api/api-types';

/**
 * Failure returned by the admin audience API.
 */
export class AdminApiError extends Error {
  readonly statusCode: number;
  readonly code: string;
  readonly fieldErrors: readonly FieldError[];
  constructor(statusCode: number, code: string, message: string, fieldErrors: readonly FieldError[] = []) {
    super(message);
    this.name = 'AdminApiError';
    this.statusCode = statusCode;
    this.code = code;
    this.fieldErrors = fieldErrors;
  }
}

/**
 * Arabic message safe to show for a failed admin request.
 */
export function describeAdminError(error: unknown): string {
  if (!(error instanceof AdminApiError)) {
    return 'تعذّر الاتصال بالخادم. تحقق من تشغيل واجهة الإدارة ثم أعد المحاولة.';
  }
  if (error.statusCode === 0 || error.statusCode >= 500) {
    return 'تعذّر الاتصال بالخادم. تحقق من تشغيل واجهة الإدارة ثم أعد المحاولة.';
  }
  if (error.statusCode === 401) {
    return 'تعذّر تسجيل الدخول. تحقق من بيانات الحساب.';
  }
  if (error.statusCode === 404) {
    return 'السجل غير موجود.';
  }
  if (error.code === 'MOBILE_NUMBER_IN_USE') {
    return 'رقم الموبايل مستخدم لحساب آخر.';
  }
  if (error.code === 'ADMIN_SELF_DISABLE') {
    return 'ما فيك توقف حسابك. حساب إدارة ثانٍ يقدر يوقفه.';
  }
  if (error.code === 'LAST_ACTIVE_ADMIN') {
    return 'لازم يبقى حساب إدارة فعّال واحد على الأقل.';
  }
  if (error.code === 'AREA_GOVERNORATE_MISMATCH') {
    return 'المنطقة لا تتبع المحافظة المختارة.';
  }
  if (error.statusCode === 409) {
    return 'هذه القيمة مستخدمة مسبقاً.';
  }
  if (error.statusCode === 422) {
    return 'راجع الحقول المطلوبة. بعض القيم غير مقبولة.';
  }
  if (error.code === 'MANUFACTURER_INACTIVE') {
    return 'الشركة المصنعة متوقفة ولا يمكن اختيارها.';
  }
  if (error.code === 'PRODUCT_HAS_INVOICES') {
    return 'يوجد فواتير لهذا المنتج، لا يمكن حذفه.';
  }
  if (error.code === 'IMAGE_STORAGE_FAILED') {
    return 'تعذّر حفظ صورة المنتج. أعد المحاولة.';
  }
  if (error.code === 'MANUFACTURER_HAS_PRODUCTS') {
    return 'يوجد منتجات لهذه الشركة المصنعة، لا يمكن حذفها.';
  }
  if (error.code === 'WAREHOUSE_HAS_PRODUCTS') {
    return 'يوجد منتجات في هذا المستودع، لا يمكن حذفه.';
  }
  if (error.code === 'WAREHOUSE_HAS_INVOICES') {
    return 'يوجد فواتير مرتبطة بهذا المستودع، لا يمكن حذفه.';
  }
  if (error.code === 'RESERVED_STOCK_LOCKED') {
    return 'الكمية الفعلية لا يمكن أن تكون أقل من الكمية المحجوزة.';
  }
  if (error.code === 'PRIMARY_WAREHOUSE_REQUIRED') {
    return 'يجب تعيين مستودع أساسي واحد بالضبط.';
  }
  if (error.code === 'WAREHOUSE_LINK_DUPLICATED') {
    return 'لا يمكن ربط المنتج بالمستودع نفسه مرتين.';
  }
  if (error.code === 'ORDER_LIMIT_INVALID') {
    return 'الحد الأقصى للطلب يجب أن يكون أكبر من الحد الأدنى أو مساوياً له.';
  }
  if (error.code === 'OFFER_INVALID') {
    return 'العرض الفعّال يحتاج وحدات مدفوعة ومجانية وتاريخ نهاية بعد البداية.';
  }
  if (error.code === 'USD_PRICE_REQUIRED') {
    return 'أسعار الدولار مطلوبة لعملة الفاتورة أو لحساب الليرة.';
  }
  if (error.code === 'SYP_PRICE_REQUIRED') {
    return 'أسعار الليرة مطلوبة لعملة الفاتورة.';
  }
  if (error.code === 'PRICE_INVALID') {
    return 'أدخل سعراً أكبر من صفر.';
  }
  if (error.code === 'ORDER_MINIMUM_INVALID') {
    return 'حد الطلب يجب أن يكون صفراً أو أكبر، وبحد أقصى خانتين عشريتين.';
  }
  if (error.code === 'INSUFFICIENT_STOCK') {
    return 'الكمية المتاحة في المستودع المسجّل لا تكفي.';
  }
  if (error.code === 'INVOICE_NOTES_REQUIRED') {
    return 'اكتب الملاحظات لأن الفاتورة عُدّلت قبل الموافقة.';
  }
  if (error.code === 'INVOICE_LAST_ITEM') {
    return 'لا يمكن حذف آخر عنصر في الفاتورة. ارفض الفاتورة إذا لزم الأمر.';
  }
  if (error.code === 'INVOICE_NOT_PENDING') {
    return 'يمكن تعديل الفاتورة فقط وهي قيد المراجعة.';
  }
  if (error.code === 'REJECTION_REASON_INACTIVE') {
    return 'سبب الرفض المختار متوقف. اختر سبباً فعّالاً أو ارفض بدون سبب.';
  }
  if (error.code === 'DRIVER_INACTIVE') {
    return 'حساب السائق متوقف ولا يمكن إسناد فاتورة إليه.';
  }
  if (error.code === 'ORDER_NOT_READY') {
    return 'لا يُسنَد سائق قبل أن تُراجَع كل فواتير الطلب، مع موافقة واحدة على الأقل.';
  }
  if (error.code === 'ORDER_ALREADY_ASSIGNED') {
    return 'هذا الطلب عند سائق مسبقاً. يمكن إعادة الإسناد بعد تسجيل نتيجة التوصيل.';
  }
  if (error.code === 'INVOICE_NOT_APPROVED') {
    return 'لا يمكن إسناد إلا فاتورة موافق عليها أو فاتورة عادت للمستودع.';
  }
  if (error.code === 'INVOICE_ALREADY_ASSIGNED') {
    return 'هذه الفاتورة مسندة لسائق مسبقاً.';
  }
  if (error.code === 'RETURN_NOT_ALLOWED') {
    return 'لا يمكن إرجاع هذه الفاتورة. الإرجاع مسموح فقط إذا لم تُسلَّم أو سُلّمت دون تحصيل.';
  }
  if (error.code === 'RETURN_ALREADY_RECORDED') {
    return 'أُرجعت هذه الفاتورة إلى المستودع مسبقاً.';
  }
  if (error.code === 'RECEIPT_AMOUNT_MISMATCH') {
    return 'مبلغ الإيصال يجب أن يساوي مجموع الفواتير المختارة كاملاً.';
  }
  if (error.code === 'INVOICE_NOT_DUE' || error.code === 'INVOICE_ALREADY_PAID') {
    return 'الإيصال يغطي فواتير سُلّمت ولم تُحصَّل بعد فقط.';
  }
  if (error.code === 'INVOICE_CURRENCY_MISMATCH') {
    return 'كل الفواتير في الإيصال يجب أن تكون بعملة واحدة.';
  }
  if (error.code === 'INVOICE_PHARMACY_MISMATCH') {
    return 'إحدى الفواتير لا تتبع هذه الصيدلية.';
  }
  if (error.code === 'SETTLEMENT_AMOUNT_MISMATCH') {
    return 'مبلغ التسليم يجب أن يساوي التحصيلات المختارة كاملة.';
  }
  if (error.code === 'SETTLEMENT_PAYMENT_MISMATCH') {
    return 'التسليم يشمل تحصيلات هذا السائق وبنفس العملة فقط.';
  }
  if (error.code === 'COLLECTION_ALREADY_SETTLED') {
    return 'إحدى التحصيلات سُلّمت للإدارة مسبقاً.';
  }
  if (error.code === 'REPORT_PERIOD_INVALID') {
    return 'تاريخ البداية يجب أن يكون قبل تاريخ النهاية أو مساوياً له.';
  }
  if (error.message.trim().length > 0 && error.statusCode < 500) {
    return error.message;
  }
  return 'تعذّرت العملية. أعد المحاولة.';
}
