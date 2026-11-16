import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:lifeflow/features/accounts/accounts_controller.dart';
import 'package:lifeflow/data/repositories/account_repository.dart';
import 'package:lifeflow/data/models/account.dart';

class MockAccountRepository extends Mock implements AccountRepository {}

Account _makeAccount({
  int id = 1,
  AccountType type = AccountType.bankAccount,
  String currency = 'AED',
}) {
  final acc = Account()
    ..id = id
    ..uid = 'uid-$id'
    ..name = 'Account $id'
    ..type = type
    ..currency = currency
    ..initialBalance = 0
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
  return acc;
}

void main() {
  late MockAccountRepository mockRepo;
  late AccountsController controller;

  setUp(() {
    mockRepo = MockAccountRepository();
    when(
      () => mockRepo.getAllIncludingArchived(),
    ).thenAnswer((_) async => []);
    controller = AccountsController(accountRepo: mockRepo);
  });

  group('AccountsController archived accounts', () {
    test('loads archived accounts with their balances', () async {
      final old = _makeAccount(id: 9)..isArchived = true;
      when(() => mockRepo.getAll()).thenAnswer((_) async => []);
      when(() => mockRepo.getAllBalances()).thenAnswer((_) async => {});
      when(() => mockRepo.getAllCommittedAmounts()).thenAnswer((_) async => {});
      when(
        () => mockRepo.getAllIncludingArchived(),
      ).thenAnswer((_) async => [old, _makeAccount(id: 1)]);
      when(() => mockRepo.getBalance(9)).thenAnswer((_) async => 120.0);

      await controller.loadData();

      expect(controller.state.archived.map((a) => a.id), [9]);
      expect(controller.state.balances[9], 120.0);
    });

    test('unarchive restores and reloads', () async {
      when(() => mockRepo.unarchive(9)).thenAnswer((_) async {});
      when(() => mockRepo.getAll()).thenAnswer((_) async => []);
      when(() => mockRepo.getAllBalances()).thenAnswer((_) async => {});
      when(() => mockRepo.getAllCommittedAmounts()).thenAnswer((_) async => {});

      await controller.unarchive(9);

      verify(() => mockRepo.unarchive(9)).called(1);
      verify(() => mockRepo.getAll()).called(1);
    });
  });

  // ── loadData ──────────────────────────────────────────────────────────────────
  group('AccountsController.loadData', () {
    test('loads accounts and balances on success', () async {
      final accounts = [_makeAccount(id: 1), _makeAccount(id: 2)];
      when(() => mockRepo.getAll()).thenAnswer((_) async => accounts);
      when(() => mockRepo.getAllBalances()).thenAnswer((_) async => {1: 5000.0, 2: 3000.0});
      when(() => mockRepo.getAllCommittedAmounts()).thenAnswer((_) async => {});

      await controller.loadData();

      expect(controller.state.isLoading, isFalse);
      expect(controller.state.accounts.length, 2);
      expect(controller.state.balances[1], 5000.0);
      expect(controller.state.error, isNull);
    });

    test('sets error when repository throws', () async {
      when(() => mockRepo.getAll()).thenThrow(Exception('DB error'));

      await controller.loadData();

      expect(controller.state.isLoading, isFalse);
      expect(controller.state.error, isNotNull);
      expect(controller.state.error, contains('DB error'));
    });

    test('clears previous error on successful load', () async {
      // First load fails
      when(() => mockRepo.getAll()).thenThrow(Exception('Fail'));
      await controller.loadData();
      expect(controller.state.error, isNotNull);

      // Second load succeeds
      when(() => mockRepo.getAll()).thenAnswer((_) async => []);
      when(() => mockRepo.getAllBalances()).thenAnswer((_) async => {});
      when(() => mockRepo.getAllCommittedAmounts()).thenAnswer((_) async => {});
      await controller.loadData();
      expect(controller.state.error, isNull);
    });
  });

  // ── archive ───────────────────────────────────────────────────────────────────
  group('AccountsController.archive', () {
    test('calls archive then reloads', () async {
      when(() => mockRepo.archive(1)).thenAnswer((_) async {});
      when(() => mockRepo.getAll()).thenAnswer((_) async => []);
      when(() => mockRepo.getAllBalances()).thenAnswer((_) async => {});
      when(() => mockRepo.getAllCommittedAmounts()).thenAnswer((_) async => {});

      await controller.archive(1);

      verify(() => mockRepo.archive(1)).called(1);
      verify(() => mockRepo.getAll()).called(1);
    });

    test('sets error when archive throws', () async {
      when(() => mockRepo.archive(1)).thenThrow(Exception('Archive failed'));

      await controller.archive(1);

      expect(controller.state.error, isNotNull);
    });
  });

  // ── deleteIfEmpty ─────────────────────────────────────────────────────────────
  group('AccountsController.deleteIfEmpty', () {
    test('reloads and returns true when delete succeeds', () async {
      when(() => mockRepo.deleteIfEmpty(1)).thenAnswer((_) async => true);
      when(() => mockRepo.getAll()).thenAnswer((_) async => []);
      when(() => mockRepo.getAllBalances()).thenAnswer((_) async => {});
      when(() => mockRepo.getAllCommittedAmounts()).thenAnswer((_) async => {});

      final result = await controller.deleteIfEmpty(1);

      expect(result, isTrue);
      verify(() => mockRepo.getAll()).called(1);
    });

    test('does not reload when account has transactions (returns false)', () async {
      when(() => mockRepo.deleteIfEmpty(1)).thenAnswer((_) async => false);

      final result = await controller.deleteIfEmpty(1);

      expect(result, isFalse);
      verifyNever(() => mockRepo.getAll());
    });

    test('returns false and sets error when delete throws', () async {
      when(() => mockRepo.deleteIfEmpty(1)).thenThrow(Exception('Delete failed'));

      final result = await controller.deleteIfEmpty(1);

      expect(result, isFalse);
      expect(controller.state.error, isNotNull);
    });
  });

  // ── initial state ─────────────────────────────────────────────────────────────
  group('AccountsController initial state', () {
    test('starts empty with no loading or error', () {
      expect(controller.state.accounts, isEmpty);
      expect(controller.state.balances, isEmpty);
      expect(controller.state.isLoading, isFalse);
      expect(controller.state.error, isNull);
    });
  });
}
