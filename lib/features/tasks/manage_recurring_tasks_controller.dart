import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/task_item.dart';
import '../../data/repositories/task_repository.dart';

/// One [TaskItem] per recurring series (the live occurrence when there is
/// one, otherwise the most recent completed row) — enough to describe and
/// act on the whole series from a management UI.
class ManageRecurringTasksState {
  final List<TaskItem> series;
  final bool isLoading;
  final String? error;

  ManageRecurringTasksState({
    this.series = const [],
    this.isLoading = false,
    this.error,
  });

  ManageRecurringTasksState copyWith({
    List<TaskItem>? series,
    bool? isLoading,
    String? error,
  }) {
    return ManageRecurringTasksState(
      series: series ?? this.series,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  List<TaskItem> get active => series.where((t) => !t.isSeriesPaused).toList()
    ..sort(
      (a, b) => (a.dueDate ?? DateTime(2100)).compareTo(b.dueDate ?? DateTime(2100)),
    );

  List<TaskItem> get paused => series.where((t) => t.isSeriesPaused).toList()
    ..sort(
      (a, b) => (a.dueDate ?? DateTime(2100)).compareTo(b.dueDate ?? DateTime(2100)),
    );
}

class ManageRecurringTasksController extends StateNotifier<ManageRecurringTasksState> {
  ManageRecurringTasksController({TaskRepository? taskRepo})
      : _taskRepo = taskRepo ?? TaskRepository(),
        super(ManageRecurringTasksState());

  final TaskRepository _taskRepo;

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final series = await _taskRepo.getSeriesRepresentatives();
      state = state.copyWith(series: series, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> togglePaused(TaskItem representative) async {
    final seriesId = representative.seriesId;
    if (seriesId == null) return;
    try {
      await _taskRepo.toggleSeriesPaused(seriesId, !representative.isSeriesPaused);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteSeries(String seriesId) async {
    try {
      await _taskRepo.deleteEntireSeries(seriesId);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  /// Finds dead duplicate series left behind by the historical backup-restore
  /// bug: series where every row is completed (no live occurrence) AND whose
  /// title+schedule matches at least one other equally-dead series. These are
  /// pure clutter — a live task is never part of one, since it isn't "dead".
  Future<List<TaskItem>> findCleanupCandidates() async {
    try {
      return await _findCleanupCandidates();
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return [];
    }
  }

  Future<List<TaskItem>> _findCleanupCandidates() async {
    final all = await _taskRepo.getAll();
    final recurring = all.where((t) => t.isRecurring).toList();

    final bySeries = <String, List<TaskItem>>{};
    for (final t in recurring) {
      final key = t.seriesId ?? 'row_${t.id}';
      bySeries.putIfAbsent(key, () => []).add(t);
    }

    final deadSeriesIdsBySignature = <String, List<String>>{};
    for (final entry in bySeries.entries) {
      final rows = entry.value;
      if (!rows.every((t) => t.isCompleted)) continue; // has a live occurrence
      final rep = rows.first;
      final signature =
          '${rep.title}_${rep.recurrenceType.index}_${rep.recurrenceInterval}';
      deadSeriesIdsBySignature.putIfAbsent(signature, () => []).add(entry.key);
    }

    final candidates = <TaskItem>[];
    for (final seriesIds in deadSeriesIdsBySignature.values) {
      if (seriesIds.length <= 1) continue; // a single dead series isn't a "duplicate"
      for (final id in seriesIds) {
        candidates.add(bySeries[id]!.first);
      }
    }
    return candidates;
  }

  /// Deletes every series found by [findCleanupCandidates]. Returns how many
  /// series were removed.
  Future<int> cleanupDuplicates() async {
    try {
      final candidates = await _findCleanupCandidates();
      var deleted = 0;
      for (final candidate in candidates) {
        final seriesId = candidate.seriesId;
        if (seriesId != null) {
          await _taskRepo.deleteEntireSeries(seriesId);
        } else {
          // Legacy row predating the seriesId field — nothing to group by,
          // so delete just this row rather than silently skipping it (that
          // used to leave the "Found N" / "Removed N" counts mismatched).
          await _taskRepo.delete(candidate.id);
        }
        deleted++;
      }
      await loadData();
      return deleted;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return 0;
    }
  }
}

final manageRecurringTasksProvider = StateNotifierProvider<
    ManageRecurringTasksController, ManageRecurringTasksState>(
  (ref) => ManageRecurringTasksController(),
);
