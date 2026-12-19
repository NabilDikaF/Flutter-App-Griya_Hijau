import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

void main() {
  group('KprCalculator', () {
    test('calculates standard monthly annuity installment correctly', () {
      // P = 850.000.000 - 20% (170.000.000) = 680.000.000
      // r = 6.5 / 1200 = 0.0054166667, n = 15 * 12 = 180
      // M ≈ 5.923.530
      final KprCalculationResult result = KprCalculator.calculate(
        propertyPrice: 850000000,
        dpPercent: 20,
        tenorYears: 15,
        annualInterestRate: 6.5,
      );

      expect(result.dpAmount, 170000000);
      expect(result.loanPrincipal, 680000000);
      expect(result.tenorMonths, 180);
      expect(result.monthlyInstallment, 5923530);
    });

    test('falls back to P / n when interest rate is 0%', () {
      // P = 600.000.000 - 20% = 480.000.000, n = 10 * 12 = 120 => M = 4.000.000
      final KprCalculationResult result = KprCalculator.calculate(
        propertyPrice: 600000000,
        dpPercent: 20,
        tenorYears: 10,
        annualInterestRate: 0,
      );

      expect(result.loanPrincipal, 480000000);
      expect(result.tenorMonths, 120);
      expect(result.monthlyInstallment, 4000000);
    });

    test('handles NaN, Infinity, negative infinity, and pow overflow without throwing', () {
      final KprCalculationResult nanInputs = KprCalculator.calculate(
        propertyPrice: 800000000,
        dpPercent: double.nan,
        tenorYears: 15,
        annualInterestRate: double.nan,
      );
      expect(nanInputs.dpPercent, 0.0);
      expect(nanInputs.annualInterestRate, 0.0);
      expect(nanInputs.monthlyInstallment, (800000000 / 180).round());

      final KprCalculationResult infRate = KprCalculator.calculate(
        propertyPrice: 800000000,
        dpPercent: double.infinity,
        tenorYears: 10,
        annualInterestRate: double.infinity,
      );
      expect(infRate.dpPercent, 99.0);
      expect(infRate.annualInterestRate, 0.0);
      expect(infRate.monthlyInstallment, (8000000 / 120).round());

      final KprCalculationResult negInf = KprCalculator.calculate(
        propertyPrice: 800000000,
        dpPercent: double.negativeInfinity,
        tenorYears: 0,
        annualInterestRate: double.negativeInfinity,
      );
      expect(negInf.dpPercent, 0.0);
      expect(negInf.tenorMonths, 12);
      expect(negInf.monthlyInstallment, (800000000 / 12).round());

      final KprCalculationResult powOverflow = KprCalculator.calculate(
        propertyPrice: 800000000,
        dpPercent: 20,
        tenorYears: 5000,
        annualInterestRate: 50,
      );
      expect(powOverflow.monthlyInstallment, greaterThan(0));
    });
  });

  group('KprCalculatorCard widget', () {
    testWidgets('displays mandatory disclaimer and updates installment when tenor changes', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: KprCalculatorCard(propertyPrice: 850000000),
            ),
          ),
        ),
      );

      expect(find.text(CompanyConfig.kprDisclaimer), findsOneWidget);
      expect(find.text('Rp 5.923.530 / bln'), findsOneWidget);

      await tester.tap(find.text('20 Tahun'));
      await tester.pump();

      expect(find.text('Rp 5.069.897 / bln'), findsOneWidget);
    });
  });

  group('Native Mobile Design System (Phase 1)', () {
    test('uses 4pt/8pt spacing tokens and tabular figures helper', () {
      expect(AppSpacing.cardPadding, 16);
      expect(AppSpacing.fieldGap, 8);
      expect(AppSpacing.touchTarget, 48);
      expect(AppSpacing.sheetRadius, 24);
      expect(AppSpacing.whatsappButtonHeight, 56);

      final TextStyle numericStyle = AppTypography.numeric(AppTypography.h2);
      expect(numericStyle.fontFeatures, contains(const FontFeature.tabularFigures()));
    });

    testWidgets('showAppModalBottomSheet lifts content above keyboard insets on 360x640', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      tester.view.devicePixelRatio = 1.0;
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    showAppModalBottomSheet<void>(
                      context,
                      builder: (_) => const SingleChildScrollView(
                        padding: EdgeInsets.all(AppSpacing.pagePadding),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            TextField(key: Key('sheet_input')),
                          ],
                        ),
                      ),
                    );
                  },
                  child: const Text('Buka Sheet'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Sheet'));
      await tester.pumpAndSettle();

      final Finder input = find.byKey(const Key('sheet_input'));
      expect(input, findsOneWidget);
      expect(tester.getRect(input).bottom, lessThanOrEqualTo(640 - 260));
      expect(tester.takeException(), isNull);
    });
  });
}
