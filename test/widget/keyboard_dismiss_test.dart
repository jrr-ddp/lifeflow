import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/widgets/keyboard_dismiss.dart';

void main() {
  Widget app() => MaterialApp(
    builder: (context, child) => KeyboardDismiss(child: child!),
    home: const Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            TextField(key: Key('field')),
            SizedBox(height: 300, child: Center(child: Text('empty area'))),
          ],
        ),
      ),
    ),
  );

  FocusNode? focused() => FocusManager.instance.primaryFocus;
  bool fieldFocused(WidgetTester tester) =>
      focused()?.context?.findAncestorStateOfType<EditableTextState>() != null;

  testWidgets('tapping outside the field lets go of it', (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.byKey(const Key('field')));
    await tester.pump();
    expect(fieldFocused(tester), isTrue);

    await tester.tap(find.text('empty area'));
    await tester.pump();
    expect(fieldFocused(tester), isFalse);
  });

  testWidgets('keyboard closed by the system lets go of the field', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.tap(find.byKey(const Key('field')));
    await tester.pump();

    tester.view.viewInsets = const FakeViewPadding(bottom: 800);
    await tester.pump();
    expect(fieldFocused(tester), isTrue);

    // Keyboard hidden via its own hide key / back gesture.
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();
    expect(fieldFocused(tester), isFalse);
    addTearDown(tester.view.reset);
  });
}
