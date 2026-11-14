import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import 'life_button.dart';
import 'motion.dart';

/// One button in a [SheetActionBar].
class SheetAction {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  /// Red tile (Delete, Erase).
  final bool destructive;

  /// Full-width gradient button under the tiles (Edit, Mark paid).
  final bool primary;

  const SheetAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.destructive = false,
    this.primary = false,
  });
}

/// Buttons at the bottom of a details pop-up. Secondary actions are equal
/// tiles with the icon above the label (they never squeeze or wrap);
/// primary actions are full-width gradient buttons below them.
class SheetActionBar extends StatelessWidget {
  final List<SheetAction> actions;

  const SheetActionBar({super.key, required this.actions});

  @override
  Widget build(BuildContext context) {
    final tiles = actions.where((a) => !a.primary).toList();
    final primaries = actions.where((a) => a.primary).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tiles.isNotEmpty)
          Row(
            children: [
              for (final (i, a) in tiles.indexed) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: EntranceMotion(
                    index: i,
                    style: EntranceStyle.soft,
                    child: _ActionTile(action: a),
                  ),
                ),
              ],
            ],
          ),
        for (final (i, a) in primaries.indexed) ...[
          SizedBox(height: tiles.isEmpty && i == 0 ? 0 : 12),
          EntranceMotion(
            index: tiles.length + i,
            style: EntranceStyle.soft,
            child: LifeButton(label: a.label, icon: a.icon, onPressed: a.onTap),
          ),
        ],
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  final SheetAction action;

  const _ActionTile({required this.action});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = action.destructive
        ? (isDark ? LifeFlowPalette.darkDanger : LifeFlowPalette.lightDanger)
        : LifeFlowPalette.brandEndOf(context);

    return Semantics(
      button: true,
      label: action.label,
      excludeSemantics: true,
      child: Pressable(
        child: Material(
          color: color.withValues(alpha: isDark ? 0.14 : 0.08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LifeFlowTheme.buttonRadius),
            side: BorderSide(color: color.withValues(alpha: 0.25)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              HapticFeedback.mediumImpact();
              action.onTap();
            },
            child: SizedBox(
              height: 62,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(action.icon, color: color, size: 22),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        action.label,
                        maxLines: 1,
                        style: TextStyle(
                          color: color,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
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
    );
  }
}
