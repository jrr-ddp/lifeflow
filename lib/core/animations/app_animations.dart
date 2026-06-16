import 'package:flutter/material.dart';

/// Animation utilities for LifeFlow
/// Provides consistent, smooth animations throughout the app

class AppAnimations {
  // Standard durations
  static const Duration fast = Duration(milliseconds: 200);
  static const Duration normal = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 500);

  // Standard curves
  static const Curve bounceIn = Curves.easeOutBack;
  static const Curve smoothIn = Curves.easeInOut;
  static const Curve quickOut = Curves.easeOut;

  /// Slide in from bottom animation
  static Widget slideInFromBottom({
    required Widget child,
    required Animation<double> animation,
    Duration? delay,
  }) {
    final delayedAnimation = delay != null
        ? CurvedAnimation(
            parent: animation,
            curve: Interval(delay.inMilliseconds / 1000, 1.0, curve: smoothIn),
          )
        : animation;

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.3),
        end: Offset.zero,
      ).animate(delayedAnimation),
      child: FadeTransition(opacity: delayedAnimation, child: child),
    );
  }

  /// Scale and fade in animation
  static Widget scaleIn({
    required Widget child,
    required Animation<double> animation,
    Duration? delay,
  }) {
    final delayedAnimation = delay != null
        ? CurvedAnimation(
            parent: animation,
            curve: Interval(delay.inMilliseconds / 1000, 1.0, curve: bounceIn),
          )
        : CurvedAnimation(parent: animation, curve: bounceIn);

    return ScaleTransition(
      scale: Tween<double>(begin: 0.8, end: 1.0).animate(delayedAnimation),
      child: FadeTransition(opacity: delayedAnimation, child: child),
    );
  }

  /// Bounce animation for buttons
  static Widget bounceButton({
    required Widget child,
    required VoidCallback onTap,
  }) {
    return _BounceButton(onTap: onTap, child: child);
  }
}

/// Bounce button widget
class _BounceButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _BounceButton({required this.child, required this.onTap});

  @override
  State<_BounceButton> createState() => _BounceButtonState();
}

class _BounceButtonState extends State<_BounceButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onTapDown(TapDownDetails details) async {
    await _controller.forward();
  }

  Future<void> _onTapUp(TapUpDetails details) async {
    await _controller.reverse();
    widget.onTap();
  }

  Future<void> _onTapCancel() async {
    await _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}

/// Animated list item that slides and fades in
class AnimatedListItem extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration delay;

  const AnimatedListItem({
    super.key,
    required this.child,
    required this.index,
    this.delay = const Duration(milliseconds: 50),
  });

  @override
  State<AnimatedListItem> createState() => _AnimatedListItemState();
}

class _AnimatedListItemState extends State<AnimatedListItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeOut);

    // Stagger the animation based on index
    Future.delayed(widget.delay * widget.index, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppAnimations.slideInFromBottom(
      animation: _animation,
      child: widget.child,
    );
  }
}

/// Shimmer loading effect — theme-aware, works correctly in both light and dark mode.
class ShimmerLoading extends StatefulWidget {
  final Widget child;

  const ShimmerLoading({super.key, required this.child});

  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1400),
      vsync: this,
    )..repeat();
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark ? const Color(0xFF1D2A3D) : const Color(0xFFE4E9EF);
    final highlight = isDark ? const Color(0xFF2C3D54) : const Color(0xFFF4F6F9);

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        // Clamp stops to [0,1] to prevent gradient assertion errors.
        final v = _animation.value;
        final s0 = (v - 0.35).clamp(0.0, 1.0);
        final s1 = v.clamp(0.0, 1.0);
        final s2 = (v + 0.35).clamp(0.0, 1.0);

        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: const Alignment(-1.5, -0.5),
              end: const Alignment(1.5, 0.5),
              colors: [base, highlight, base],
              stops: [s0, s1, s2],
            ).createShader(bounds);
          },
          child: widget.child,
        );
      },
    );
  }
}
