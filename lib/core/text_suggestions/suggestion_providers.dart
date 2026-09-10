import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar_community/isar.dart';

import '../../data/local/isar_service.dart';
import '../../data/models/bill.dart';
import '../../data/models/task_item.dart';
import '../../data/models/transaction.dart';
import '../../data/models/transfer.dart';
import 'suggestion_ranking.dart';

/// Free-text fields that offer in-app autocomplete from the user's own past
/// entries. Each maps to one collection + column.
enum SuggestionField {
  transactionNote,
  billName,
  taskTitle,
  taskDescription,
  transferNote,
}

/// How many recent rows to scan per field. Plenty for a personal-finance
/// history; the ranking then collapses these to a handful of distinct values.
const _scanLimit = 1000;

/// Past values for one field, newest first. `autoDispose` so every screen that
/// mounts a field gets a fresh read — a value saved earlier in the same
/// session shows up as a suggestion next time the field opens.
final fieldSuggestionSamplesProvider = FutureProvider.autoDispose
    .family<List<SuggestionSample>, SuggestionField>((ref, field) async {
  final isar = IsarService.db;

  switch (field) {
    case SuggestionField.transactionNote:
      final rows = await isar.transactions
          .where()
          .sortByDateDesc()
          .limit(_scanLimit)
          .findAll();
      return [
        for (final r in rows)
          if (r.note != null) SuggestionSample(r.note!, r.date),
      ];

    case SuggestionField.billName:
      final rows = await isar.bills
          .where()
          .sortByUpdatedAtDesc()
          .limit(_scanLimit)
          .findAll();
      return [for (final r in rows) SuggestionSample(r.name, r.updatedAt)];

    case SuggestionField.taskTitle:
      final rows = await isar.taskItems
          .where()
          .sortByUpdatedAtDesc()
          .limit(_scanLimit)
          .findAll();
      return [for (final r in rows) SuggestionSample(r.title, r.updatedAt)];

    case SuggestionField.taskDescription:
      final rows = await isar.taskItems
          .where()
          .sortByUpdatedAtDesc()
          .limit(_scanLimit)
          .findAll();
      return [
        for (final r in rows)
          if (r.description != null)
            SuggestionSample(r.description!, r.updatedAt),
      ];

    case SuggestionField.transferNote:
      final rows = await isar.transfers
          .where()
          .sortByDateDesc()
          .limit(_scanLimit)
          .findAll();
      return [
        for (final r in rows)
          if (r.note != null) SuggestionSample(r.note!, r.date),
      ];
  }
});
