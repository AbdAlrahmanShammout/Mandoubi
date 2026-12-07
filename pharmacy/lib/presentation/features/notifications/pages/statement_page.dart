import 'package:flutter/material.dart';
import 'package:pharmacy/core/di/injection.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/notifications/statement_summary.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/notification_repository.dart';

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
      appBar: AppBar(title: const Text('كشف الحساب')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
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
                  Text(statement.pharmacyName, style: AppTypeScale.pageTitleStyle),
                  const SizedBox(height: 12),
                  for (final CurrencyBalance balance in statement.currencies)
                    Text(
                      'المستحق ${_money(balance.outstanding, balance.currency)}',
                      style: AppTypeScale.bodyStyle,
                    ),
                  const SizedBox(height: 16),
                  const Text('فواتير غير مدفوعة', style: AppTypeScale.bodyStyle),
                  if (statement.unpaidInvoices.isEmpty)
                    const Text('لا توجد فواتير مستحقة'),
                  for (final UnpaidInvoiceSummary invoice in statement.unpaidInvoices)
                    ListTile(
                      title: Text('فاتورة ${invoice.invoiceId}'),
                      subtitle: Text('الطلب ${invoice.orderId}'),
                      trailing: Text(_money(invoice.amount, invoice.currency)),
                    ),
                ],
              ],
            ),
    );
  }
}

String _money(String amount, String currency) {
  final String label = currency == 'USD' ? 'دولار' : 'ل.س';
  return '$amount $label';
}
