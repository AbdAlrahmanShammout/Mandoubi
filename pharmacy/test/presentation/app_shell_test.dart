import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/core/theme/app_theme.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/presentation/core/app/app_shell.dart';

void main() {
  test('phone type stays smaller than the admin desktop scale', () {
    expect(AppTypeScale.pageTitle, lessThan(26));
    expect(AppTypeScale.navLabel, lessThan(15));
    expect(AppTypeScale.button, lessThan(16));
    expect(AppTypeScale.wordmark, lessThan(20));
    expect(AppTypeScale.signInHeadline, lessThan(38));
    expect(AppTypeScale.body, greaterThanOrEqualTo(14));
    expect(AppTypeScale.navLabel, greaterThanOrEqualTo(11));
  });

  testWidgets('shell title and navigation use the phone scale', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: AppShell(),
        ),
      ),
    );
    final Text title = tester.widget<Text>(
      find.byKey(const Key('shell-page-title')),
    );
    expect(title.style?.fontSize, AppTypeScale.pageTitle);
    expect(find.text('الفاتورة'), findsOneWidget);
    await tester.tap(find.text('الفاتورة'));
    await tester.pumpAndSettle();
    final Text invoiceTitle = tester.widget<Text>(
      find.byKey(const Key('shell-page-title')),
    );
    expect(invoiceTitle.data, 'الفاتورة');
    expect(invoiceTitle.style?.fontSize, AppTypeScale.pageTitle);
    expect(tester.takeException(), isNull);
  });
}
