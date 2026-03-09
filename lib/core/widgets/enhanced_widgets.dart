import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Enhanced Summary Card with SOLID theme colors + accent border
class EnhancedSummaryCard extends StatefulWidget {
  final String title;
  final double amount;
  final IconData icon;
  final List<Color> gradientColors; // We'll use first color only
  final int index;

  const EnhancedSummaryCard({
    super.key,
    required this.title,
    required this.amount,
    required this.icon,
    required this.gradientColors,
    this.index = 0,
  });

  @override
  State<EnhancedSummaryCard> createState() => _EnhancedSummaryCardState();
}

class _EnhancedSummaryCardState extends State<EnhancedSummaryCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.6)),
    );

    Future.delayed(Duration(milliseconds: widget.index * 100), () {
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
    final accentColor = widget.gradientColors.first;

    return ScaleTransition(
      scale: _scaleAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Card(
          elevation: 2,
          child: Container(
            decoration: BoxDecoration(
              // ✅ Subtle left border accent
              border: Border(left: BorderSide(color: accentColor, width: 4)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                },
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(widget.icon, color: accentColor, size: 28),
                      const SizedBox(height: 8),
                      Text(
                        widget.title,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TweenAnimationBuilder<double>(
                        duration: const Duration(milliseconds: 800),
                        tween: Tween(begin: 0.0, end: widget.amount),
                        builder: (context, value, child) {
                          return Text(
                            value.toStringAsFixed(2),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: accentColor,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Enhanced Quick Action Button with theme colors
class EnhancedQuickActionButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final List<Color> gradientColors;
  final VoidCallback onTap;

  const EnhancedQuickActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.gradientColors,
    required this.onTap,
  });

  @override
  State<EnhancedQuickActionButton> createState() =>
      _EnhancedQuickActionButtonState();
}

class _EnhancedQuickActionButtonState extends State<EnhancedQuickActionButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final accentColor = widget.gradientColors.first;

    return GestureDetector(
      onTapDown: (_) {
        setState(() => _isPressed = true);
        HapticFeedback.mediumImpact();
      },
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Card(
          elevation: 2,
          child: Container(
            decoration: BoxDecoration(
              // ✅ Top border accent
              border: Border(top: BorderSide(color: accentColor, width: 3)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onTap,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(widget.icon, color: accentColor, size: 32),
                      const SizedBox(height: 8),
                      Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: accentColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Same gradient colors (we just use first color as accent)
class AppGradients {
  static const List<Color> income = [Color(0xFF11998e), Color(0xFF38ef7d)];
  static const List<Color> expense = [Color(0xFFeb3349), Color(0xFFf45c43)];
  static const List<Color> balance = [Color(0xFF4facfe), Color(0xFF00f2fe)];
  static const List<Color> addIncome = [Color(0xFF56ab2f), Color(0xFFa8e063)];
  static const List<Color> addExpense = [Color(0xFFff6b6b), Color(0xFFee5a6f)];
  static const List<Color> addBill = [Color(0xFFf7971e), Color(0xFFffd200)];
  static const List<Color> addTask = [Color(0xFF667eea), Color(0xFF764ba2)];
  static const List<Color> addService = [Color(0xFFf093fb), Color(0xFFf5576c)];
}
