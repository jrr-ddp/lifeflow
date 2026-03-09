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

/// Shimmer loading effect
class ShimmerLoading extends StatefulWidget {
  final Widget child;

  const ShimmerLoading({super.key, required this.child});

  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.grey.shade300,
                Colors.grey.shade100,
                Colors.grey.shade300,
              ],
              stops: [
                _controller.value - 0.3,
                _controller.value,
                _controller.value + 0.3,
              ],
            ).createShader(bounds);
          },
          child: widget.child,
        );
      },
    );
  }
}
