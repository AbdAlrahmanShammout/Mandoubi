import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/holdings/cash_holding.dart';
import 'package:delivery/domain/entities/holdings/cash_position.dart';
import 'package:delivery/domain/entities/tasks/invoice_currency.dart';
import 'package:delivery/domain/entities/tasks/money_total.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/holding_repository.dart';
import 'package:delivery/presentation/core/widgets/delivery_surfaces.dart';
import 'package:delivery/presentation/features/tasks/task_labels.dart';

/// Cash the driver still holds and must hand to the platform owner.
class HoldingsPage extends StatefulWidget {
  const HoldingsPage({this.repository, super.key});

  final HoldingRepository? repository;

  @override
  State<HoldingsPage> createState() => _HoldingsPageState();
}

class _HoldingsPageState extends State<HoldingsPage> {
  CashPosition? _position;
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final HoldingRepository? repository = widget.repository;
    if (repository == null) {
      setState(() {
        _isLoading = false;
        _error = 'تعذر قراءة العهدة';
      });
      return;
    }
    setState(() => _isLoading = true);
    final result = await repository.readPosition();
    if (!mounted) {
      return;
    }
    result.fold(
      (Failure failure) => setState(() {
        _isLoading = false;
        _error = failure.message;
      }),
      (CashPosition position) => setState(() {
        _isLoading = false;
        _position = position;
        _error = null;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final CashPosition? position = _position;
    if (_isLoading && position == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error!,
                key: const Key('holdings-error'),
                style: AppTypeScale.bodyStyle.copyWith(color: AppColors.danger),
              ),
            ),
          if (position != null && position.holdings.isEmpty)
            const _EmptyHoldings(),
          if (position != null)
            for (final CashHolding holding in position.holdings) ...[
              _HoldingCard(holding: holding),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _HoldingCard extends StatelessWidget {
  const _HoldingCard({required this.holding});

  final CashHolding holding;

  @override
  Widget build(BuildContext context) {
    final bool isDollar = holding.currency == InvoiceCurrency.usd;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.inset),
          decoration: DeliverySurfaces.darkPanel(accentEdge: true),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isDollar ? 'الدولار' : 'الليرة السورية',
                style: AppTypeScale.labelStyle.copyWith(color: AppColors.mint),
              ),
              const SizedBox(height: 6),
              Text(
                'للتسليم لصاحب المنصة',
                style: AppTypeScale.captionStyle.copyWith(
                  color: const Color(0xFFA4B7AE),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _money(holding.held, holding.currency),
                key: Key('holding-due-${holding.currency.apiValue}'),
                style: AppTypeScale.signInHeadlineStyle.copyWith(
                  color: Colors.white,
                  fontSize: 28,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'هذا المبلغ معك الآن ويجب تسليمه.',
                style: AppTypeScale.captionStyle.copyWith(
                  color: const Color(0xFF9FB4AC),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: DeliverySurfaces.card(),
          child: Column(
            children: [
              _FactRow(
                label: 'قبضته',
                value: _money(holding.collected, holding.currency),
              ),
              _FactRow(
                label: 'سلّمته',
                value: _money(holding.handedOver, holding.currency),
                isLast: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.inset),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: AppTypeScale.captionStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTypeScale.labelStyle,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHoldings extends StatelessWidget {
  const _EmptyHoldings();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: DeliverySurfaces.card(),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'لا يوجد مبلغ للتسليم',
            key: Key('holdings-empty'),
            style: AppTypeScale.pageTitleStyle,
          ),
          SizedBox(height: 4),
          Text(
            'عندما تقبض ثمن فاتورة يظهر هنا المبلغ الذي يجب تسليمه لصاحب المنصة.',
            style: AppTypeScale.captionStyle,
          ),
        ],
      ),
    );
  }
}

String _money(String amount, InvoiceCurrency currency) {
  return TaskLabels.money(MoneyTotal(currency: currency, amount: amount));
}
