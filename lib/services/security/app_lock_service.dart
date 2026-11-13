import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/navigator_key.dart';
import '../../data/repositories/auth_repository.dart';
import '../../features/auth/pin_verification_screen.dart';
import 'secure_storage_service.dart';

/// App lock: the user stays logged in (like banking apps), but the app asks
/// for the PIN / biometric
///  - on every cold start (handled by LifeFlowApp's home selection), and
///  - when it comes back from the background after the auto-lock timeout
///    (handled by [AppLockObserver] pushing an [AppLockRoute]).
class AppLockService {
  AppLockService._();
  static final AppLockService instance = AppLockService._();

  /// Auto-lock choices offered in Settings (seconds; -1 = only on restart).
  static const Map<int, String> timeoutOptions = {
    0: 'Immediately',
    30: 'After 30 seconds',
    60: 'After 1 minute',
    300: 'After 5 minutes',
    900: 'After 15 minutes',
    -1: 'Only when the app restarts',
  };

  static String labelFor(int seconds) =>
      timeoutOptions[seconds] ?? 'After $seconds seconds';

  /// Whether a background period of [away] should lock the app, given the
  /// user's auto-lock setting.
  static bool shouldLock({required Duration away, required int timeoutSeconds}) {
    if (timeoutSeconds < 0) return false;
    return away >= Duration(seconds: timeoutSeconds);
  }

  /// True once the user has entered the PIN (or set one up) in this process.
  /// Decides whether a cold-start home shows the PIN screen or the app.
  bool sessionUnlocked = false;

  int _lockScreensVisible = 0;

  /// A PIN screen is currently on screen (cold start, login, or resume lock),
  /// so no second lock screen should be stacked on top of it.
  bool get isLockScreenVisible => _lockScreensVisible > 0;
  void lockScreenShown() => _lockScreensVisible++;
  void lockScreenHidden() {
    if (_lockScreensVisible > 0) _lockScreensVisible--;
  }

  int _externalAuthDepth = 0;
  DateTime? _externalAuthStarted;
  DateTime? _lastExternalAuthEnd;

  /// The system biometric prompt can briefly pause the app. Without this,
  /// unlocking with a fingerprint under "Immediately" would count as leaving
  /// the app and lock it again straight away.
  void beginExternalAuth() {
    _externalAuthDepth++;
    _externalAuthStarted = DateTime.now();
  }

  void endExternalAuth() {
    if (_externalAuthDepth > 0) _externalAuthDepth--;
    _lastExternalAuthEnd = DateTime.now();
  }

  /// Time-limited, so a prompt that never reports back can't switch the
  /// auto-lock off for the rest of the session.
  bool get _externalAuthActive {
    final now = DateTime.now();
    final started = _externalAuthStarted;
    if (_externalAuthDepth > 0 &&
        started != null &&
        now.difference(started) < const Duration(minutes: 2)) {
      return true;
    }
    final end = _lastExternalAuthEnd;
    return end != null && now.difference(end) < const Duration(seconds: 2);
  }

  /// Shortest time away that locks when the app was only covered (Recent
  /// Apps, notification shade) rather than fully sent to the background, so
  /// a quick glance at a notification doesn't lock under "Immediately".
  static const coveredGrace = Duration(seconds: 3);

  /// Lock decision for one absence. [fullyBackgrounded] is false when
  /// Android only paused the app (e.g. it sat in the Recent Apps screen).
  static bool shouldLockAfter({
    required Duration away,
    required int timeoutSeconds,
    required bool fullyBackgrounded,
  }) {
    if (!shouldLock(away: away, timeoutSeconds: timeoutSeconds)) return false;
    return fullyBackgrounded || away >= coveredGrace;
  }

  /// Shortest inactivity that can lock. Also the idle limit for
  /// "Immediately", which can't mean "lock the instant you stop touching".
  static const minIdleLock = Duration(seconds: 30);
  static const immediateIdleLock = Duration(minutes: 1);

  /// Lock decision while the app stays open on screen but untouched.
  static bool shouldIdleLock({
    required Duration idle,
    required int timeoutSeconds,
  }) {
    if (timeoutSeconds < 0) return false;
    final limit = timeoutSeconds == 0
        ? immediateIdleLock
        : Duration(seconds: timeoutSeconds);
    return idle >= (limit < minIdleLock ? minIdleLock : limit);
  }
}

/// Watches the app lifecycle and locks the app when it returns from the
/// background after the auto-lock timeout. Mounted once, above the
/// navigator, via MaterialApp.builder.
class AppLockObserver extends StatefulWidget {
  const AppLockObserver({super.key, required this.child});
  final Widget child;

  @override
  State<AppLockObserver> createState() => _AppLockObserverState();
}

class _AppLockObserverState extends State<AppLockObserver>
    with WidgetsBindingObserver {
  final _service = AppLockService.instance;

  /// When the app last left the screen. Starts at `inactive`, because
  /// opening Recent Apps on many phones only pauses the app and never sends
  /// `hidden`/`paused`, which is why waiting there never locked.
  DateTime? _leftAt;
  bool _fullyBackgrounded = false;

  /// Last touch/scroll inside the app, for the inactivity lock: the app is
  /// open on screen but nobody uses it (phone left on the table).
  DateTime _lastActivity = DateTime.now();
  bool _resumed = true;
  Timer? _idleTimer;
  bool _idleCheckRunning = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _idleTimer = Timer.periodic(const Duration(seconds: 5), (_) => _checkIdle());
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _markActive([PointerEvent? _]) => _lastActivity = DateTime.now();

  bool get _keyboardOpen {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    return views.isNotEmpty && views.first.viewInsets.bottom > 0;
  }

  Future<void> _checkIdle() async {
    if (!_resumed || _idleCheckRunning) return;
    if (_service.isLockScreenVisible || _service._externalAuthActive) {
      _markActive();
      return;
    }
    // Typing on the on-screen keyboard doesn't send touch events to the
    // app, so never lock mid-typing.
    if (_keyboardOpen) {
      _markActive();
      return;
    }
    final idle = DateTime.now().difference(_lastActivity);
    if (idle < AppLockService.minIdleLock) return;

    _idleCheckRunning = true;
    try {
      final timeout = await SecureStorageService.instance.getAutoLockSeconds();
      if (AppLockService.shouldIdleLock(idle: idle, timeoutSeconds: timeout)) {
        await _lock();
      }
    } finally {
      _idleCheckRunning = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _resumed = false;
    switch (state) {
      case AppLifecycleState.inactive:
        if (_leftAt == null && !_service._externalAuthActive) {
          _leftAt = DateTime.now();
          _fullyBackgrounded = false;
        }
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        if (_service._externalAuthActive) break;
        _leftAt ??= DateTime.now();
        _fullyBackgrounded = true;
      case AppLifecycleState.resumed:
        _resumed = true;
        _markActive();
        final since = _leftAt;
        final full = _fullyBackgrounded;
        _leftAt = null;
        _fullyBackgrounded = false;
        if (since != null) {
          _maybeLock(DateTime.now().difference(since), fullyBackgrounded: full);
        }
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _maybeLock(
    Duration away, {
    required bool fullyBackgrounded,
  }) async {
    try {
      final storage = SecureStorageService.instance;
      final timeout = await storage.getAutoLockSeconds();
      if (!AppLockService.shouldLockAfter(
        away: away,
        timeoutSeconds: timeout,
        fullyBackgrounded: fullyBackgrounded,
      )) {
        return;
      }
      await _lock();
    } catch (e) {
      debugPrint('App lock check failed: $e');
    }
  }

  /// Shows the PIN screen on top of the app, if the user is logged in, has a
  /// PIN, and no PIN screen is already showing.
  Future<void> _lock() async {
    try {
      if (_service.isLockScreenVisible) return;
      if (!await AuthRepository().isLoggedIn()) return;
      if (!await SecureStorageService.instance.isPinSetup()) return;
      if (_service.isLockScreenVisible) return; // re-check after the awaits

      rootNavigatorKey.currentState?.push(AppLockRoute());
    } catch (e) {
      debugPrint('App lock failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _markActive,
        onPointerMove: _markActive,
        onPointerSignal: _markActive,
        child: widget.child,
      );
}

/// Full-screen PIN route shown on top of whatever the user was doing, so
/// their place in the app is kept after unlocking.
///
/// It can't be dismissed with the back button, and a programmatic
/// `Navigator.pop` from a screen underneath (e.g. a progress dialog closing
/// while the app is locked) is held back instead of removing the lock. Held
/// pops are replayed after unlocking so that dialog still closes.
class AppLockRoute extends PageRoute<Object?> {
  AppLockRoute() : super(settings: const RouteSettings(name: 'app-lock'));

  bool _unlocking = false;
  final List<Object?> _deferredPops = [];

  @override
  bool didPop(Object? result) {
    if (_unlocking) return super.didPop(result);
    _deferredPops.add(result);
    return false;
  }

  @visibleForTesting
  void unlockForTest() => _unlock();

  void _unlock() {
    final nav = navigator;
    if (nav == null || _unlocking) return;
    _unlocking = true;
    final pending = List<Object?>.of(_deferredPops);
    _deferredPops.clear();
    nav.removeRoute(this);
    for (final result in pending) {
      if (nav.canPop()) nav.pop(result);
    }
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return PopScope(
      canPop: false,
      child: PinVerificationScreen(onUnlocked: _unlock),
    );
  }

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => Duration.zero;
}
