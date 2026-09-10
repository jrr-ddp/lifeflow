import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/account_repository.dart';
import 'account_history_entry.dart';

/// Full activity history for one account, newest-first.
///
/// Keyed by account id. Filtering (all / in / out) is done in the screen from
/// this one list, so switching filters never re-queries. Call
/// `ref.invalidate(accountHistoryProvider(id))` after editing an underlying
/// transaction or transfer to refresh.
final accountHistoryProvider = FutureProvider.family
    .autoDispose<List<AccountHistoryEntry>, int>((ref, accountId) {
  return AccountRepository().getAccountHistory(accountId);
});
