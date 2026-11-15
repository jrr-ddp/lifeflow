import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/widgets/life_dialog.dart';
import 'package:lifeflow/services/backup_service.dart';
import 'package:lifeflow/widgets/currency_selector_dialog.dart';
import 'package:lifeflow/widgets/restore_preview_dialog.dart';

import 'helpers/test_helpers.dart';

/// A page with one button that runs [onPressed] with a context below the
/// MaterialApp, so dialogs can open.
Widget _app(
  void Function(BuildContext) onPressed, {
  double width = 411,
  double textScale = 1,
}) => MaterialApp(
  theme: LifeFlowTheme.lightTheme,
  home: MediaQuery(
    data: MediaQueryData(
      size: Size(width, 800),
      textScaler: TextScaler.linear(textScale),
    ),
    child: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => onPressed(context),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  setUpAll(loadRealisticFont);

  testWidgets('confirm returns true on the main button, false on Cancel', (
    tester,
  ) async {
    bool? result;
    await tester.pumpWidget(
      _app(
        (c) async => result = await showLifeConfirm(
          c,
          icon: Icons.logout_rounded,
          title: 'Log out?',
          confirmLabel: 'Log out',
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(result, isTrue);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('choice sheet returns the picked value, including null', (
    tester,
  ) async {
    (int?,)? picked;
    await tester.pumpWidget(
      _app(
        (c) async => picked = await showLifeChoiceSheet<int?>(
          c,
          title: 'Default account',
          selected: 2,
          choices: const [
            LifeChoice(value: null, title: 'No default'),
            LifeChoice(value: 1, title: 'Cash'),
            LifeChoice(value: 2, title: 'ENBD Card'),
          ],
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    await tester.tap(find.text('No default'));
    await tester.pumpAndSettle();
    expect(picked, isNotNull, reason: 'a choice, not a dismiss');
    expect(picked!.$1, isNull);
  });

  testWidgets('progress pop-up shows live status and closes', (tester) async {
    final status = ValueNotifier('Starting restore…');
    late BuildContext ctx;
    await tester.pumpWidget(
      _app((c) {
        ctx = c;
        showLifeProgress(
          c,
          icon: Icons.restore_rounded,
          title: 'Restoring…',
          status: status,
        );
      }),
    );
    await tester.tap(find.text('open'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Starting restore…'), findsOneWidget);
    status.value = 'Restoring bills (3/7)';
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Restoring bills (3/7)'), findsOneWidget);
    Navigator.pop(ctx);
    await tester.pumpAndSettle();
    expect(find.text('Restoring…'), findsNothing);
  });

  testWidgets('pop-ups fit small phones with large text', (tester) async {
    final backup = BackupData(
      transactions: 1234,
      bills: 56,
      tasks: 789,
      services: 12,
      assets: 4,
      categories: 31,
      recurring: 9,
      accounts: 6,
      transfers: 22,
      exportDate: '2026-11-14T20:15:00',
      appVersion: '1.4.2+42',
    );
    final openers = <String, void Function(BuildContext)>{
      'clear': (c) => showLifeConfirm(
        c,
        icon: Icons.delete_forever_rounded,
        destructive: true,
        title: 'Clear all data?',
        message: 'This permanently deletes:',
        bullets: const [
          'All transactions & transfers',
          'All bills & recurring entries',
          'All tasks & services',
          'All accounts & assets',
          'Custom categories',
        ],
        note: 'App settings (PIN, theme, currency) are kept.',
        confirmLabel: 'Delete all',
      ),
      'notice': (c) => showLifeNotice(
        c,
        icon: Icons.task_alt_rounded,
        title: 'Export successful!',
        message: 'Your data was exported as CSV files.',
        bullets: const ['Excel analysis', 'Data portability'],
        note: 'Moving to a new phone? Use "Create Backup" instead.',
      ),
      'restore': (c) => showDialog<void>(
        context: c,
        builder: (_) =>
            RestorePreviewDialog(backupData: backup, onRestore: (_) {}),
      ),
      'currency': (c) => showDialog<void>(
        context: c,
        builder: (_) => const CurrencySelector(),
      ),
      'choices': (c) => showLifeChoiceSheet<int>(
        c,
        title: 'Lock LifeFlow',
        subtitle: 'Ask for your PIN again after…',
        selected: 60,
        choices: const [
          LifeChoice(value: 0, title: 'Immediately', icon: Icons.lock),
          LifeChoice(value: 60, title: 'After 1 minute', icon: Icons.lock),
          LifeChoice(value: 300, title: 'After 5 minutes', icon: Icons.lock),
        ],
        footer: 'It always asks when the app is opened fresh.',
      ),
    };

    for (final width in [320.0, 360.0]) {
      for (final scale in [1.0, 1.3]) {
        for (final e in openers.entries) {
          await tester.pumpWidget(
            _app(e.value, width: width, textScale: scale),
          );
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '${e.key} at $width @ $scale',
          );
        }
      }
    }
  });
}
