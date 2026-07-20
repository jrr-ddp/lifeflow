import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';

// Re-exported (not called from here) so `quickAddMain` is included in the
// compiled Dart program — QuickAddActivity looks it up by name at runtime,
// which only works for code reachable from this root library.
export 'quick_add_main.dart';

void main() async {
  await bootstrap(() => const ProviderScope(child: LifeFlowApp()));
}
