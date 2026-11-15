import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Shared motion pieces so every animated screen moves the same way.
/// Everything starts when it scrolls into view (not all at once on page
/// load) and respects the phone's "Remove animations" setting.
class LifeFlowMotion {
  LifeFlowMotion._();

  static const countDuration = Duration(milliseconds: 1200);
  static const entranceDuration = Duration(milliseconds: 480);
  static const entranceStagger = Duration(milliseconds: 70);

  /// Cards that come into view while scrolling: quick and with no wait, so
  /// a list never looks empty while it moves.
  static const scrollInDuration = Duration(milliseconds: 220);
  static const chartDuration = Duration(milliseconds: 1400);
  static const curve = Curves.easeOutCubic;

  /// False when the user turned animations off in Android settings.
  static bool enabled(BuildContext context) =>
      !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
}

/// Calls [onReveal] once, the first time the widget is on screen (at least
/// a little of it above the bottom edge). Works inside any scroll view.
mixin RevealOnScroll<T extends StatefulWidget> on State<T> {
  ScrollPosition? _position;
  ScrollableState? _scrollable;
  bool revealed = false;

  /// True when the widget was already on screen when it was first built
  /// (page load / section opened), false when it came into view by
  /// scrolling.
  bool revealedOnLoad = false;

  /// How far up from the bottom of the scroll area the widget must come (as
  /// a fraction of its height) before it counts as seen.
  double get revealInset => 0.12;

  void onReveal();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _attach());
  }

  void _attach() {
    if (!mounted || revealed) return;
    if (!LifeFlowMotion.enabled(context)) {
      _reveal();
      return;
    }
    final scrollable = Scrollable.maybeOf(context, axis: Axis.vertical);
    // Nothing scrolls → it is on screen as soon as its tab is shown.
    _scrollable = scrollable;
    _position = scrollable?.position;
    _check();
    _watchFrames();
  }

  /// Checks again after every frame until seen. Scrolling is not the only
  /// way into view: data loading, a card above shrinking or a short list
  /// that cannot scroll all move things on screen without a scroll event,
  /// and a scroll-only check left those cards invisible. When nothing
  /// changes no frames are drawn, so this costs nothing while idle.
  void _watchFrames() {
    if (!mounted || revealed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || revealed) return;
      _check();
      _watchFrames();
    });
  }

  void _check() {
    if (!mounted || revealed) return;
    // The main tabs are all built at app start and kept alive while hidden
    // (IndexedStack marks them not visible). Wait until the tab is shown,
    // or the motion plays where nobody can see it.
    if (!TickerMode.valuesOf(context).enabled || !Visibility.of(context)) {
      return;
    }
    if (_scrollable == null) {
      _reveal();
      return;
    }
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final viewport = _scrollable?.context.findRenderObject();
    if (viewport is! RenderBox || !viewport.hasSize) return;
    final vpTop = viewport.localToGlobal(Offset.zero).dy;
    final vpHeight = viewport.size.height;
    final top = box.localToGlobal(Offset.zero).dy;
    if (top < vpTop + vpHeight * (1 - revealInset) &&
        top + box.size.height > vpTop) {
      _reveal();
    }
  }

  void _reveal() {
    revealed = true;
    // "On load" (full one-after-another entrance) only while the list is
    // still at its top — page open, tab first shown, data just loaded.
    // Lazy lists build cards while the user scrolls; those are already on
    // screen when they first check and must count as scrolled in.
    final p = _position;
    final atTop =
        p == null || !p.hasPixels || p.pixels <= p.minScrollExtent + 1;
    revealedOnLoad = atTop;
    _position = null;
    _scrollable = null;
    onReveal();
  }
}

/// Animates a number: counts up from 0 the first time it is seen, and
/// rolls from the old value to the new one whenever [value] changes (e.g.
/// switching month).
class CountUp extends StatefulWidget {
  final double value;
  final Widget Function(BuildContext context, double value) builder;
  final Duration duration;

  const CountUp({
    super.key,
    required this.value,
    required this.builder,
    this.duration = LifeFlowMotion.countDuration,
  });

  @override
  State<CountUp> createState() => _CountUpState();
}

class _CountUpState extends State<CountUp> with RevealOnScroll {
  @override
  void onReveal() => setState(() {});

  @override
  Widget build(BuildContext context) {
    if (!LifeFlowMotion.enabled(context)) {
      return widget.builder(context, widget.value);
    }
    // Hold at 0 until seen, then count; later changes roll from the
    // current number.
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: revealed ? widget.value : 0),
      duration: widget.duration,
      curve: Curves.easeOutQuart,
      builder: (context, v, _) => widget.builder(context, v),
    );
  }
}

/// How an [EntranceMotion] comes in.
enum EntranceStyle {
  /// Fade in while rising from below.
  rise,

  /// Fade in while growing from slightly smaller, with a small bounce.
  pop,

  /// Slide in from the left edge.
  fromLeft,

  /// Slide in from the right edge.
  fromRight,

  /// Tip forward like a card flipping up into place.
  flip,

  /// A short, gentle rise — for rows inside a card that just opened.
  soft,
}

/// Brings a widget in with [style] when it scrolls into view. [index]
/// staggers items that appear together so they arrive one after another.
class EntranceMotion extends StatefulWidget {
  final Widget child;
  final int index;
  final EntranceStyle style;

  const EntranceMotion({
    super.key,
    required this.child,
    this.index = 0,
    this.style = EntranceStyle.rise,
  });

  @override
  State<EntranceMotion> createState() => _EntranceMotionState();
}

class _EntranceMotionState extends State<EntranceMotion>
    with SingleTickerProviderStateMixin, RevealOnScroll {
  Timer? _timer;
  late final AnimationController _controller;

  @override
  void initState() {
    // Made now, not lazily: with animations off the build never touches it,
    // and a controller first created in dispose() looks up a dead tree.
    _controller = AnimationController(
      vsync: this,
      duration: LifeFlowMotion.entranceDuration,
    );
    super.initState();
  }

  /// Start the moment any part of the card peeks in at the bottom.
  @override
  double get revealInset => 0;

  /// True when this card came into view by scrolling (quick, gentle move).
  bool _scrolledIn = false;

  @override
  void onReveal() {
    // Things scrolled into view come in at once and fast — waiting made
    // lists look empty for a moment while scrolling.
    if (!revealedOnLoad) {
      _scrolledIn = true;
      _controller.duration = LifeFlowMotion.scrollInDuration;
      _controller.forward();
      return;
    }
    // On page load, cards on screen arrive one after another.
    final steps = widget.index.clamp(0, 8);
    final delay = LifeFlowMotion.entranceStagger * steps;
    if (delay == Duration.zero) {
      _controller.forward();
    } else {
      _timer = Timer(delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!LifeFlowMotion.enabled(context)) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        final e = LifeFlowMotion.curve.transform(t);
        final opacity = Curves.easeOut.transform(t);
        if (_scrolledIn) {
          return Opacity(
            opacity: 0.35 + 0.65 * opacity,
            child: Transform.translate(
              offset: Offset(0, 12 * (1 - e)),
              child: child,
            ),
          );
        }
        switch (widget.style) {
          case EntranceStyle.rise:
            return Opacity(
              opacity: opacity,
              child: Transform.translate(
                offset: Offset(0, 40 * (1 - e)),
                child: child,
              ),
            );
          case EntranceStyle.pop:
            final s = 0.82 + 0.18 * Curves.easeOutBack.transform(t);
            return Opacity(
              opacity: opacity,
              child: Transform.scale(scale: s, child: child),
            );
          case EntranceStyle.fromLeft:
          case EntranceStyle.fromRight:
            final dir = widget.style == EntranceStyle.fromLeft ? -1 : 1;
            return Opacity(
              opacity: opacity,
              child: Transform.translate(
                offset: Offset(dir * 70 * (1 - e), 0),
                child: child,
              ),
            );
          case EntranceStyle.soft:
            return Opacity(
              opacity: opacity,
              child: Transform.translate(
                offset: Offset(0, 14 * (1 - e)),
                child: child,
              ),
            );
          case EntranceStyle.flip:
            return Opacity(
              opacity: opacity,
              child: Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0012)
                  ..rotateX((1 - e) * math.pi / 5),
                child: child,
              ),
            );
        }
      },
    );
  }
}

/// 0 until the widget scrolls into view, then 1 — lets a chart draw its
/// values from zero so it "grows" in where the user can see it; after that,
/// data changes animate normally.
class GrowIn extends StatefulWidget {
  final Widget Function(BuildContext context, double progress) builder;

  const GrowIn({super.key, required this.builder});

  @override
  State<GrowIn> createState() => _GrowInState();
}

class _GrowInState extends State<GrowIn> with RevealOnScroll {
  @override
  void onReveal() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final p = !LifeFlowMotion.enabled(context) || revealed ? 1.0 : 0.0;
    return widget.builder(context, p);
  }
}

/// Wraps each card of a page in an [EntranceMotion], one after another.
/// Spacers (`SizedBox` / `Divider`) are left as they are and don't use up a
/// stagger step. The first card uses [firstStyle] (e.g. a hero flip).
List<Widget> staggeredEntrances(
  List<Widget> children, {
  EntranceStyle style = EntranceStyle.rise,
  EntranceStyle? firstStyle,
  int startIndex = 0,
}) {
  var index = startIndex;
  return [
    for (final child in children)
      if (child is SizedBox || child is Divider)
        child
      else
        EntranceMotion(
          index: index,
          style: index++ == startIndex ? (firstStyle ?? style) : style,
          child: child,
        ),
  ];
}

/// Shrinks its child slightly while a finger is down, like a physical
/// button. Doesn't take the tap itself, so any InkWell / GestureDetector
/// inside still works.
class Pressable extends StatefulWidget {
  final Widget child;
  final double pressedScale;

  const Pressable({super.key, required this.child, this.pressedScale = 0.97});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    if (!LifeFlowMotion.enabled(context)) return widget.child;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? widget.pressedScale : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
