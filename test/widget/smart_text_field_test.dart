import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/text_suggestions/suggestion_providers.dart';
import 'package:lifeflow/core/text_suggestions/suggestion_ranking.dart';
import 'package:lifeflow/core/widgets/smart_text_field.dart';

import 'helpers/test_helpers.dart';

Override _samples(List<String> values) {
  return fieldSuggestionSamplesProvider.overrideWith(
    (ref, field) async => [
      for (final v in values) SuggestionSample(v, DateTime(2024, 1, 1)),
    ],
  );
}

Widget _host(Widget child, {List<Override> overrides = const []}) =>
    testApp(Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: child)),
        overrides: overrides);

void main() {
  group('SmartTextField', () {
    testWidgets('shows a mic button when voice is enabled', (tester) async {
      await tester.pumpWidget(_host(SmartTextField(controller: TextEditingController())));
      expect(find.byIcon(Icons.mic_none), findsOneWidget);
    });

    testWidgets('no mic button when voice is disabled', (tester) async {
      await tester.pumpWidget(
        _host(
          SmartTextField(
            controller: TextEditingController(),
            enableVoice: false,
          ),
        ),
      );
      expect(find.byIcon(Icons.mic_none), findsNothing);
    });

    testWidgets('suggests a matching past value and fills the field on tap', (
      tester,
    ) async {
      final controller = TextEditingController();
      await tester.pumpWidget(
        _host(
          SmartTextField(
            controller: controller,
            suggestionField: SuggestionField.transactionNote,
            enableVoice: false,
          ),
          overrides: [
            _samples(['Purchased from Amazon', 'Netflix', 'Groceries']),
          ],
        ),
      );
      await tester.pump(); // resolve the FutureProvider

      await tester.enterText(find.byType(TextField), 'amaz');
      await tester.pumpAndSettle();

      expect(find.text('Purchased from Amazon'), findsOneWidget);
      expect(find.text('Netflix'), findsNothing);

      await tester.tap(find.text('Purchased from Amazon'));
      await tester.pumpAndSettle();

      expect(controller.text, 'Purchased from Amazon');
    });

    testWidgets('no dropdown before the user types', (tester) async {
      await tester.pumpWidget(
        _host(
          SmartTextField(
            controller: TextEditingController(),
            suggestionField: SuggestionField.billName,
            enableVoice: false,
          ),
          overrides: [
            _samples(['Rent', 'Electricity']),
          ],
        ),
      );
      await tester.pump();
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();

      expect(find.text('Rent'), findsNothing);
      expect(find.text('Electricity'), findsNothing);
    });
  });
}
