import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Expandable Floating Action Button with premium modern styling
class ExpandableFAB extends StatefulWidget {
  final List<FABMenuItem> items;

  const ExpandableFAB({super.key, required this.items});

  @override
  State<ExpandableFAB> createState() => _ExpandableFABState();
}

class _ExpandableFABState extends State<ExpandableFAB>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _expandAnimation;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 260),
      vsync: this,
    );
    _expandAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open() {
    setState(() => _isExpanded = true);
    _controller.forward();
    HapticFeedback.mediumImpact();
  }

  void _close() {
    setState(() => _isExpanded = false);
    _controller.reverse();
  }

  void _toggle() {
    if (_isExpanded) {
      _close();
    } else {
      _open();
    }
  }

  Future<void> _handleItemTap(FABMenuItem item) async {
    HapticFeedback.mediumImpact();
    _close();

    await Future.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;

    await item.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fabTheme = Theme.of(context).floatingActionButtonTheme;
    final fabBackground =
        fabTheme.backgroundColor ?? Theme.of(context).colorScheme.primary;

    return SizedBox(
      width: 300,
      height: 560,
      child: Stack(
        alignment: Alignment.bottomRight,
        clipBehavior: Clip.none,
        children: [
          if (_isExpanded)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _close,
                child: AnimatedOpacity(
                  opacity: _isExpanded ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 220),
                  child: Container(color: Colors.transparent),
                ),
              ),
            ),

          ...List.generate(
            widget.items.length,
            (index) =>
                _buildMenuItem(widget.items[index], index, widget.items.length),
          ),

          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: fabBackground.withValues(alpha: isDark ? 0.20 : 0.16),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: FloatingActionButton.extended(
                onPressed: _toggle,
                elevation: 0,
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    _isExpanded ? Icons.close : Icons.add,
                    key: ValueKey(_isExpanded),
                  ),
                ),
                label: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    _isExpanded ? 'Close' : 'Quick Add',
                    key: ValueKey(_isExpanded),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(FABMenuItem item, int index, int total) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final distance = (total - index) * 64.0;

    return AnimatedBuilder(
      animation: _expandAnimation,
      builder: (context, child) {
        final offset = distance * _expandAnimation.value;

        return Positioned(
          right: 0,
          bottom: 0,
          child: Transform.translate(
            offset: Offset(0, -offset),
            child: Opacity(
              opacity: _expandAnimation.value.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: 0.92 + (_expandAnimation.value * 0.08),
                alignment: Alignment.centerRight,
                child: IgnorePointer(
                  ignoring: !_isExpanded,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: theme.dividerColor,
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 
                                  isDark ? 0.18 : 0.06,
                                ),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Text(
                            item.label,
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        Material(
                          color: item.color,
                          shape: const CircleBorder(),
                          elevation: 0,
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => _handleItemTap(item),
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: item.color.withValues(alpha: 
                                      isDark ? 0.22 : 0.16,
                                    ),
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Icon(
                                item.icon,
                                size: 20,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// FAB Menu Item
class FABMenuItem {
  final String label;
  final IconData icon;
  final Color color;
  final Future<void> Function() onTap;

  const FABMenuItem({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}
