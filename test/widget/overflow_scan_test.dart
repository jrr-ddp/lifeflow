import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:lifeflow/features/auth/login_screen.dart';
import 'package:lifeflow/features/auth/pin_setup_screen.dart';
import 'package:lifeflow/features/auth/pin_verification_screen.dart';
import 'package:lifeflow/data/models/account.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/widgets/form_section.dart';
import 'package:lifeflow/core/widgets/lifeflow_fab.dart';
import 'package:lifeflow/features/accounts/accounts_controller.dart';
import 'package:lifeflow/features/accounts/accounts_screen.dart';
import 'package:lifeflow/features/accounts/add_edit_account_screen.dart';
import 'package:lifeflow/features/dashboard/dashboard_conroller.dart';
import 'package:lifeflow/features/dashboard/dashboard_screen.dart';
import 'package:lifeflow/features/categories/categories_screen.dart';
import 'package:lifeflow/data/models/asset.dart';
import 'package:lifeflow/features/services/add_edit_asset_screen.dart';
import 'package:lifeflow/features/services/add_edit_service_screen.dart';
import 'package:lifeflow/features/services/asset_detail_screen.dart';
import 'package:lifeflow/features/settings/about_screen.dart';
import 'package:lifeflow/features/settings/data_management_help_screen.dart';
import 'package:lifeflow/features/settings/help_screen.dart';
import 'package:lifeflow/features/settings/export_data_screen.dart';
import 'package:lifeflow/features/settings/privacy_policy_screen.dart';
import 'package:lifeflow/features/settings/terms_of_service_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:lifeflow/services/csv_export_service.dart';
import 'package:lifeflow/features/services/services_controller.dart';
import 'package:lifeflow/features/services/services_screen.dart';
import 'package:lifeflow/data/models/category.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/features/money/money_controller.dart';
import 'package:lifeflow/features/money/reports_screen.dart';
import 'package:lifeflow/features/bills/bills_controller.dart';
import 'package:lifeflow/features/bills/bills_screen.dart';
import 'package:lifeflow/features/settings/dashboard_cards_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lifeflow/features/recurring/recurring_controller.dart';
import 'package:lifeflow/features/recurring/recurring_screen.dart';
import 'package:lifeflow/features/tasks/manage_recurring_tasks_controller.dart';
import 'package:lifeflow/features/tasks/manage_recurring_tasks_screen.dart';
import 'package:lifeflow/features/tasks/tasks_controller.dart';
import 'package:lifeflow/features/tasks/tasks_screen.dart';

import 'helpers/test_helpers.dart';

// Guards against "A RenderFlex overflowed by N pixels" on small phones and
// with large system font sizes.
const _sizes = [Size(320, 640), Size(360, 740), Size(411, 891)];
const _textScales = [1.0, 1.3, 1.5];

Future<List<String>> _overflows(
  WidgetTester tester,
  Widget Function() build,
) async {
  final found = <String>[];
  await tester.pumpWidget(const SizedBox());
  for (final size in _sizes) {
    for (final scale in _textScales) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      final previous = FlutterError.onError;
      FlutterError.onError = (details) {
        final msg = details.exceptionAsString();
        if (msg.contains('overflowed')) {
          final where = details
              .toString()
              .split('\n')
              .where((l) => l.contains('lib/'))
              .take(2)
              .join(' | ');
          found.add('${size.width.toInt()}w x$scale: $msg  [$where]');
        } else {
          previous?.call(details);
        }
      };
      try {
        await tester.pumpWidget(build());
        await tester.pump(const Duration(milliseconds: 300));
      } finally {
        FlutterError.onError = previous;
      }
    }
  }
  tester.view.resetPhysicalSize();
  tester.view.resetDevicePixelRatio();
  tester.platformDispatcher.clearTextScaleFactorTestValue();
  return found;
}

Widget _scaffold(Widget body, {Widget? fab, Widget? bottom}) => testApp(
  Scaffold(
    body: SingleChildScrollView(child: body),
    floatingActionButton: fab,
    bottomNavigationBar: bottom,
  ),
);

/// The test font draws every glyph as a full square, which makes text far
/// wider than on a phone. Where a real system font is available (Segoe UI
/// on Windows, close to Inter in width), load it under the app's font
/// family so widths are realistic.
Future<void> _loadRealisticFont() async {
  const candidates = [
    'C:/Windows/Fonts/segoeui.ttf',
    'C:/Windows/Fonts/segoeuib.ttf',
  ];
  final files = candidates.map(File.new).where((f) => f.existsSync()).toList();
  if (files.isEmpty) return;
  // 'Inter_regular' is the family name GoogleFonts.inter() gives the theme.
  for (final family in ['Inter_regular', 'Roboto']) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await loader.load();
  }
}

void main() {
  final colors = LifeFlowPalette.tasksLight;

  setUpAll(_loadRealisticFont);
  setUp(
    () => FlutterSecureStorage.setMockInitialValues({
      'user_pin': '1234',
      'pin_setup_complete': 'true',
    }),
  );
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUp(
    () => PackageInfo.setMockInitialValues(
      appName: 'LifeFlow',
      packageName: 'com.watermelon.lifeflow',
      version: '1.10.12',
      buildNumber: '1234',
      buildSignature: '',
    ),
  );

  testWidgets('form building blocks do not overflow', (tester) async {
    final found = await _overflows(
      tester,
      () => _scaffold(
        Column(
          children: [
            FormSection(
              colors: colors,
              title: 'Category & account',
              icon: Icons.category_outlined,
              trailing: const Text('Optional'),
              children: [
                FormToggle<int>(
                  colors: colors,
                  selected: 0,
                  onChanged: (_) {},
                  options: const [
                    FormToggleOption(
                      value: 0,
                      label: 'Expense',
                      icon: Icons.remove_circle_outline,
                    ),
                    FormToggleOption(
                      value: 1,
                      label: 'Income',
                      icon: Icons.add_circle_outline,
                    ),
                    FormToggleOption(
                      value: 2,
                      label: 'Task',
                      icon: Icons.task_alt,
                    ),
                  ],
                ),
                const FormFieldLabel('Due date (optional)'),
                FormPickerTile(
                  colors: colors,
                  value: 'Wednesday, 30 September 2026',
                  onTap: () {},
                  onClear: () {},
                  errorText: 'Due date is required',
                ),
              ],
            ),
          ],
        ),
        fab: LifeFlowFab(
          icon: Icons.add,
          label: 'Add Recurring',
          onPressed: () {},
        ),
        bottom: FormSaveBar(
          colors: colors,
          label: 'Update Transaction',
          onPressed: () {},
        ),
      ),
    );
    expect(found, isEmpty, reason: found.join('\n'));
  });

  testWidgets('main list screens do not overflow', (tester) async {
    final now = DateTime.now();
    final skipped =
        makeTask(
            title: 'Pinpoint Fitness evening class with a long name',
            isRecurring: true,
            isCompleted: true,
            completedAt: now,
            dueDate: now.subtract(const Duration(days: 4)),
            seriesId: 's1',
          )
          ..isSkipped = true
          ..skippedCount = 4
          ..skippedThrough = now.subtract(const Duration(days: 1));
    final tasks = [
      skipped,
      makeTask(
        title: 'Kung Fu',
        isRecurring: true,
        dueDate: now.subtract(const Duration(days: 2)),
        seriesId: 's2',
      ),
      makeTask(title: 'Buy milk', dueDate: now),
      makeTask(title: 'No date task'),
    ];

    final screens = <String, Widget Function()>{
      'Tasks': () => testApp(
        const TasksScreen(),
        overrides: [tasksOverride(TasksState(tasks: tasks))],
      ),
      'Bills': () => testApp(
        const BillsScreen(),
        overrides: [
          billsOverride(
            BillsState(
              bills: [
                makeBill(name: 'Electricity and water (DEWA) monthly'),
                makeBill(name: 'Rent'),
              ],
            ),
          ),
        ],
      ),
      'Accounts': () => testApp(
        const AccountsScreen(),
        overrides: [
          accountsOverride(
            AccountsState(
              accounts: [
                makeAccount(
                    id: 3,
                    name: 'Emirates NBD Visa Infinite credit card',
                    type: AccountType.creditCard,
                  )
                  ..lastDigits = '4821'
                  ..creditLimit = 250000,
                makeAccount(name: 'Emirates NBD current account'),
                makeAccount(id: 2, name: 'Cash'),
              ],
              balances: const {3: 182345.67, 1: 1234567.89},
              committedAmounts: const {1: 12500},
            ),
          ),
        ],
      ),
      'Edit account (card preview)': () => testApp(
        AddEditAccountScreen(
          account:
              makeAccount(
                  id: 3,
                  name: 'Emirates NBD Visa Infinite credit card',
                  type: AccountType.creditCard,
                )
                ..lastDigits = '4821'
                ..creditLimit = 250000,
        ),
      ),
      'Services': () => testApp(
        const ServicesScreen(),
        overrides: [servicesOverride(_servicesState())],
      ),
      'Asset detail': () => testApp(
        const AssetDetailScreen(assetId: 1),
        overrides: [servicesOverride(_servicesState())],
      ),
      'Recurring': () => testApp(
        const RecurringScreen(),
        overrides: [
          recurringOverride(
            RecurringState(
              recurring: [
                makeRecurring(title: 'Amount for Amma, Appa and Mama'),
              ],
            ),
          ),
        ],
      ),
      'Manage recurring tasks': () => testApp(
        const ManageRecurringTasksScreen(),
        overrides: [
          manageRecurringTasksOverride(
            ManageRecurringTasksState(series: [tasks[1]]),
          ),
        ],
      ),
    };

    final all = <String>[];
    for (final entry in screens.entries) {
      final found = await _overflows(tester, entry.value);
      all.addAll(found.map((f) => '${entry.key} — $f'));
    }
    expect(all, isEmpty, reason: all.join('\n'));
  });

  // (Money is not scanned here: it reads the database in initState, which is
  // not open in tests.)
  testWidgets('dashboard screen does not overflow', (tester) async {
    final now = DateTime.now();
    final screens = <String, Widget Function()>{
      'Dashboard cards settings': () => testApp(const DashboardCardsScreen()),
      'Manage Categories': () => testApp(
        CategoriesScreen(
          loadCategories: () async => [
            for (var i = 1; i <= 9; i++)
              Category()
                ..id = i
                ..name = i == 1
                    ? 'Children education and school fees'
                    : 'Category $i'
                ..iconKey = 'category'
                ..type = CategoryType.money
                ..isCustom = i.isEven
                ..isFavorite = i % 3 == 0
                ..createdAt = now
                ..updatedAt = now,
          ],
        ),
      ),
      'Add category form': () => testApp(const AddEditCategoryScreen()),
      'Add asset form': () => testApp(const AddEditAssetScreen()),
      'Get started': () => testApp(const LoginScreen()),
      'About': () => testApp(const AboutScreen()),
      'Help & Support': () => testApp(const HelpScreen()),
      'Data management help': () =>
          testApp(const DataManagementHelpScreen()),
      'Privacy Policy': () => testApp(const PrivacyPolicyScreen()),
      'Terms of Service': () => testApp(const TermsOfServiceScreen()),
      'Unlock': () => testApp(const PinVerificationScreen()),
      'Create PIN': () => testApp(const PinSetupScreen()),
      'Change PIN': () =>
          testApp(const PinSetupScreen(mode: PinSetupMode.change)),
      'Export data': () => testApp(
        ExportDataScreen(
          loadDates: () async => {
            for (final t in ExportDataType.values) t: List.filled(123456, now),
          },
        ),
      ),
      'Add service form': () => testApp(
        AddEditServiceScreen(
          assetId: 1,
          loadAssets: () async => [
            for (final (i, name, group) in [
              (1, 'Toyota Land Cruiser 2019 family car', AssetGroup.vehicle),
              (2, 'Living Room AC', AssetGroup.home),
              (3, 'Office printer', AssetGroup.office),
            ])
              Asset()
                ..id = i
                ..name = name
                ..group = group
                ..createdAt = now
                ..updatedAt = now,
          ],
        ),
      ),
      'Reports': () => testApp(
        const Scaffold(body: ReportsScreen()),
        overrides: [
          moneyOverride(
            MoneyState(
              selectedMonth: now,
              categories: [
                for (var i = 1; i <= 7; i++)
                  Category()
                    ..id = i
                    ..name = i == 1
                        ? 'Groceries and household supplies'
                        : 'Category number $i'
                    ..iconKey = 'category'
                    ..type = CategoryType.money
                    ..isCustom = false
                    ..isFavorite = false
                    ..createdAt = now
                    ..updatedAt = now,
              ],
              transactions: [
                makeTx(type: TransactionType.income, amount: 24150, date: now),
                for (var i = 1; i <= 7; i++)
                  makeTx(amount: 123456.78 / i, date: now)..categoryId = i,
                makeTx(amount: 900, date: DateTime(now.year, now.month - 1, 5)),
                makeTx(amount: 50, currency: 'USD', date: now),
              ],
            ),
          ),
        ],
      ),
      'Dashboard': () => testApp(
        const DashboardScreen(),
        overrides: [
          dashboardOverride(
            DashboardState(
              totalIncomeByCurrency: const {'AED': 18500.75},
              totalExpenseByCurrency: const {'AED': 12345.50},
              balanceByCurrency: const {'AED': 6155.25},
              upcomingBills: [makeBill(name: 'Electricity and water bill')],
              todayTasks: [
                makeTask(title: 'Pinpoint Fitness evening class', dueDate: now),
              ],
            ),
          ),
          tasksOverride(TasksState()),
        ],
      ),
    };
    final all = <String>[];
    for (final entry in screens.entries) {
      final found = await _overflows(tester, entry.value);
      all.addAll(found.map((f) => '${entry.key} — $f'));
    }
    expect(all, isEmpty, reason: all.join('\n'));
  });
}

/// Assets with overdue, due-soon, fine and one-time services, long names.
ServicesState _servicesState() {
  final now = DateTime.now();
  return ServicesState(
    assets: [
      makeAsset(id: 1, name: 'Toyota Land Cruiser 2019 family car'),
      makeAsset(id: 2, name: 'Living Room AC', group: AssetGroup.home),
      makeAsset(id: 3, name: 'Office printer', group: AssetGroup.office),
    ],
    services: [
      makeService(
        id: 1,
        serviceType: 'Engine oil and filter change with inspection',
        lastServiceDate: now.subtract(const Duration(days: 120)),
        nextDueDate: now.subtract(const Duration(days: 30)),
        intervalDays: 90,
        cost: 1234567.5,
        notes: 'Al Futtaim service centre',
      ),
      makeService(
        id: 2,
        assetId: 2,
        serviceType: 'AC cleaning',
        lastServiceDate: now.subtract(const Duration(days: 80)),
        nextDueDate: now.add(const Duration(days: 10)),
        intervalDays: 90,
      ),
      makeService(
        id: 3,
        assetId: 1,
        serviceType: 'Tyres',
        lastServiceDate: now,
        nextDueDate: now.add(const Duration(days: 365)),
        intervalDays: 365,
      ),
      makeService(id: 4, assetId: 3, serviceType: 'Toner replaced'),
    ],
  );
}
