import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/bills/bills_screen.dart';
import 'package:lifeflow/features/bills/bills_controller.dart';
import 'package:lifeflow/data/models/bill.dart';
import 'package:lifeflow/core/widgets/skeleton_widgets.dart';
import 'helpers/test_helpers.dart';

void main() {
  group('BillsScreen', () {
    testWidgets('renders without crashing', (tester) async {
      await tester.pumpWidget(
        testApp(const BillsScreen(), overrides: [billsOverride(BillsState())]),
      );
      await tester.pump();
      expect(find.byType(BillsScreen), findsOneWidget);
    });

    testWidgets('shows "Bills & Payments" in app bar', (tester) async {
      await tester.pumpWidget(
        testApp(const BillsScreen(), overrides: [billsOverride(BillsState())]),
      );
      await tester.pump();
      expect(find.text('Bills & Payments'), findsOneWidget);
    });

    testWidgets('shows Upcoming, Overdue, Paid tabs', (tester) async {
      await tester.pumpWidget(
        testApp(const BillsScreen(), overrides: [billsOverride(BillsState())]),
      );
      await tester.pump();
      expect(find.text('Upcoming'), findsOneWidget);
      expect(find.text('Overdue'), findsOneWidget);
      expect(find.text('Paid'), findsOneWidget);
    });

    testWidgets('shows upcoming bill name', (tester) async {
      final upcomingBill = makeBill(name: 'Electricity Bill', status: BillStatus.pending);
      await tester.pumpWidget(
        testApp(
          const BillsScreen(),
          overrides: [billsOverride(BillsState(bills: [upcomingBill]))],
        ),
      );
      await tester.pump();
      expect(find.text('Electricity Bill'), findsOneWidget);
    });

    testWidgets('shows loading indicator when isLoading', (tester) async {
      await tester.pumpWidget(
        testApp(
          const BillsScreen(),
          overrides: [billsOverride(BillsState(isLoading: true))],
        ),
      );
      await tester.pump();
      expect(find.byType(SkeletonBillsContent), findsOneWidget);
    });

    testWidgets('shows paid bill after switching to Paid tab', (tester) async {
      final paidBill = makeBill(name: 'Netflix', status: BillStatus.paid);
      await tester.pumpWidget(
        testApp(
          const BillsScreen(),
          overrides: [billsOverride(BillsState(bills: [paidBill]))],
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Paid'));
      await tester.pumpAndSettle();
      expect(find.text('Netflix'), findsOneWidget);
    });

    testWidgets('shows overdue bill on Overdue tab', (tester) async {
      final overdueBill = makeBill(name: 'Overdue Rent', status: BillStatus.overdue);
      await tester.pumpWidget(
        testApp(
          const BillsScreen(),
          overrides: [billsOverride(BillsState(bills: [overdueBill]))],
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Overdue'));
      await tester.pumpAndSettle();
      expect(find.text('Overdue Rent'), findsOneWidget);
    });
  });
}
