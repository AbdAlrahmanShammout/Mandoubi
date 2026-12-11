import 'package:flutter/material.dart';
import 'package:pharmacy/core/di/injection.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/notifications/statement_summary.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/notification_repository.dart';
import 'package:pharmacy/presentation/core/widgets/pharmacy_page_header.dart';
import 'package:pharmacy/presentation/core/widgets/pharmacy_surfaces.dart';

/// Statement opened from a payment notification.
class StatementPage extends StatefulWidget {
  const StatementPage({super.key});

  @override
  State<StatementPage> createState() => _StatementPageState();
}

class _StatementPageState extends State<StatementPage> {
  StatementSummary? _statement;
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await getIt<NotificationRepository>().readStatement();
    if (!mounted) {
      return;
    }
    result.fold(
      (Failure failure) => setState(() {
        _isLoading = false;
        _error = failure.message;
      }),
      (StatementSummary statement) => setState(() {
        _isLoading = false;
        _statement = statement;
        _error = null;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final StatementSummary? statement = _statement;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const PharmacyPageHeader(
            title: 'كشف الحساب',
            subtitle: 'للقراءة فقط',
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _load,
                    child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.page),
                    children: [
                      if (_error != null)
                        Text(
                          _error!,
                          style: AppTypeScale.bodyStyle.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                      if (statement != null) ...[
                        _PharmacyCard(name: statement.pharmacyName),
                        const SizedBox(height: 12),
                        for (final CurrencyBalance balance
                            in statement.currencies) ...[
                          _BalanceCard(balance: balance),
                          const SizedBox(height: 12),
                        ],
                        const Text(
                          'فواتير غير مدفوعة',
                          style: AppTypeScale.sectionTitleStyle,
                        ),
                        const SizedBox(height: 10),
                        if (statement.unpaidInvoices.isEmpty)
                          const _EmptyInvoices(),
                        for (final UnpaidInvoiceSummary invoice
                            in statement.unpaidInvoices) ...[
                          _UnpaidInvoiceCard(invoice: invoice),
                          const SizedBox(height: 12),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          'الكشف للقراءة فقط، ولا يمكن تسجيل سند قبض هنا.',
                          style: AppTypeScale.captionStyle.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PharmacyCard extends StatelessWidget {
  const _PharmacyCard({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: PharmacySurfaces.card(accent: AppColors.national),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.nationalSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.storefront_outlined,
              size: 20,
              color: AppColors.national,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'الصيدلية',
                  style: AppTypeScale.captionStyle.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypeScale.pageTitleStyle,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance});

  final CurrencyBalance balance;

  @override
  Widget build(BuildContext context) {
    final bool isDollar = balance.currency == 'USD';
    return Container(
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: PharmacySurfaces.darkPanel(accentEdge: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isDollar ? 'الدولار' : 'الليرة السورية',
            style: AppTypeScale.labelStyle.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'المستحق',
            style: AppTypeScale.captionStyle.copyWith(
              color: const Color(0xFFA4B7AE),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _money(balance.outstanding, balance.currency),
            style: AppTypeScale.pageTitleStyle.copyWith(color: AppColors.mint),
          ),
        ],
      ),
    );
  }
}

class _UnpaidInvoiceCard extends StatelessWidget {
  const _UnpaidInvoiceCard({required this.invoice});

  final UnpaidInvoiceSummary invoice;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: PharmacySurfaces.card(accent: AppColors.warning),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.inset,
              vertical: 12,
            ),
            decoration: const BoxDecoration(
              color: AppColors.warningSoft,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppSpacing.cardRadius),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.receipt_long_outlined,
                  size: 18,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'فاتورة ${invoice.invoiceId}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypeScale.labelStyle.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.inset),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'الطلب ${invoice.orderId}',
                  style: AppTypeScale.captionStyle.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _money(invoice.amount, invoice.currency),
                  style: AppTypeScale.bodyStyle.copyWith(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyInvoices extends StatelessWidget {
  const _EmptyInvoices();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: PharmacySurfaces.card(),
      child: Text(
        'لا توجد فواتير مستحقة',
        style: AppTypeScale.bodyStyle.copyWith(color: AppColors.textSecondary),
      ),
    );
  }
}

String _money(String amount, String currency) {
  final String label = currency == 'USD' ? 'دولار' : 'ل.س';
  return '$amount $label';
}
