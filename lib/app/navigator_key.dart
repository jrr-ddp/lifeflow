import 'package:flutter/material.dart';

/// Lets code with no [BuildContext] (e.g. a notification-tap callback) push
/// routes on the app's root navigator. Kept in its own file, separate from
/// `app.dart`, so `notification_service.dart` can import it without creating
/// a circular dependency between the two.
final rootNavigatorKey = GlobalKey<NavigatorState>();
