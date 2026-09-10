import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/widgets/currency_symbol.dart';

import 'helpers/test_helpers.dart';

void main() {
  group('CurrencySymbol', () {
    testWidgets('renders the PNG glyph for AED (no text symbol)', (tester) async {
      await tester.pumpWidget(testApp(const CurrencySymbol('AED')));

      expect(find.byType(Image), findsOneWidget);
      expect(find.text('د.إ'), findsNothing);
    });

    testWidgets('renders the text symbol for a currency without a glyph', (
      tester,
    ) async {
      await tester.pumpWidget(testApp(const CurrencySymbol('USD')));

      expect(find.byType(Image), findsNothing);
      expect(find.text('\$'), findsOneWidget);
    });

    testWidgets('falls back to AED glyph for an unknown code', (tester) async {
      await tester.pumpWidget(testApp(const CurrencySymbol('ZZZ')));

      expect(find.byType(Image), findsOneWidget);
    });
  });

  group('MoneyText', () {
    testWidgets('AED shows the glyph plus a thousands-formatted amount', (
      tester,
    ) async {
      await tester.pumpWidget(testApp(const MoneyText('AED', 1234.5)));

      expect(find.byType(Image), findsOneWidget);
      expect(find.text('1,234.50'), findsOneWidget);
    });

    testWidgets('USD shows the "\$" symbol and the amount', (tester) async {
      await tester.pumpWidget(testApp(const MoneyText('USD', 42)));

      expect(find.text('\$'), findsOneWidget);
      expect(find.text('42.00'), findsOneWidget);
    });

    testWidgets('signed negative amount gets a leading minus and abs value', (
      tester,
    ) async {
      await tester.pumpWidget(
        testApp(const MoneyText('USD', -5, signed: true)),
      );

      expect(find.text('−'), findsOneWidget); // −
      expect(find.text('5.00'), findsOneWidget);
      expect(find.textContaining('-5'), findsNothing);
    });

    testWidgets('signed positive amount has no minus sign', (tester) async {
      await tester.pumpWidget(
        testApp(const MoneyText('USD', 5, signed: true)),
      );

      expect(find.text('−'), findsNothing);
    });

    testWidgets('decimals override forces a fixed number of places', (
      tester,
    ) async {
      await tester.pumpWidget(
        testApp(const MoneyText('AED', 20000, decimals: 0)),
      );

      expect(find.text('20000'), findsOneWidget);
    });
  });
}
