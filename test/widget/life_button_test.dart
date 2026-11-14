import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/widgets/life_button.dart';

Widget _host(Widget child) => MaterialApp(
  theme: LifeFlowTheme.lightTheme,
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(16), child: child),
  ),
);

void main() {
  testWidgets('tapping runs the action', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        LifeButton(
          label: 'Save',
          icon: Icons.check_rounded,
          onPressed: () => taps++,
        ),
      ),
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('loading shows a spinner and ignores taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(LifeButton(label: 'Save', loading: true, onPressed: () => taps++)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Save'), findsNothing);
    await tester.tap(find.byType(LifeButton));
    expect(taps, 0);
  });

  testWidgets('without an action it is disabled', (tester) async {
    await tester.pumpWidget(
      _host(const LifeButton(label: 'Choose what to export', onPressed: null)),
    );
    expect(
      tester.getSemantics(find.byType(LifeButton)),
      matchesSemantics(
        label: 'Choose what to export',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
      ),
    );
  });
}
