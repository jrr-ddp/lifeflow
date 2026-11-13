import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/lifeflow_theme.dart';

/// Building blocks for the add / edit forms, so they share the look of the
/// redesigned screens: a tinted page, grouped fields on rounded cards, and
/// one Save button pinned to the bottom.

/// A rounded card holding one group of form fields, with a small tinted
/// icon badge and a title.
class FormSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;
  final LifeFlowScreenColors colors;
  final Color? accent;
  final Widget? trailing;

  const FormSection({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
    required this.colors,
    this.accent,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tint = accent ?? theme.colorScheme.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.10 : 0.03),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: tint),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

/// One option of a [FormToggle].
class FormToggleOption<T> {
  final T value;
  final String label;
  final IconData? icon;

  /// Colour of the option when selected (defaults to the primary colour).
  final Color? color;

  const FormToggleOption({
    required this.value,
    required this.label,
    this.icon,
    this.color,
  });
}

/// A pill-shaped segmented toggle whose selected option fills with its own
/// colour (e.g. red Expense / green Income).
class FormToggle<T> extends StatelessWidget {
  final List<FormToggleOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final LifeFlowScreenColors colors;

  const FormToggle({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : theme.colorScheme.onSurface.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final o in options)
            Expanded(child: _segment(context, o, o.value == selected, isDark)),
        ],
      ),
    );
  }

  Widget _segment(
    BuildContext context,
    FormToggleOption<T> o,
    bool isSelected,
    bool isDark,
  ) {
    final theme = Theme.of(context);
    final color = o.color ?? theme.colorScheme.primary;
    final fg = isSelected ? color : theme.textTheme.bodySmall?.color;

    return Semantics(
      selected: isSelected,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (isSelected) return;
          HapticFeedback.selectionClick();
          onChanged(o.value);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? color.withValues(alpha: 0.20) : colors.card)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: isSelected
                  ? color.withValues(alpha: isDark ? 0.55 : 0.45)
                  : Colors.transparent,
            ),
            boxShadow: [
              if (isSelected && !isDark)
                BoxShadow(
                  color: color.withValues(alpha: 0.14),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (o.icon != null) ...[
                Icon(o.icon, size: 18, color: fg),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  o.label,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small grey caption above a field inside a [FormSection].
class FormFieldLabel extends StatelessWidget {
  final String text;
  const FormFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 2),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: Theme.of(context).textTheme.bodySmall?.color,
      ),
    ),
  );
}

/// The Save button, pinned to the bottom of the screen (use as the
/// Scaffold's bottomNavigationBar) so it is always reachable.
class FormSaveBar extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final LifeFlowScreenColors colors;
  final IconData icon;

  const FormSaveBar({
    super.key,
    required this.label,
    required this.onPressed,
    required this.colors,
    this.loading = false,
    this.icon = Icons.check_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colors.body,
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: loading ? null : onPressed,
              icon: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(icon),
              label: Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A tappable field that shows a picked value (e.g. a date) with an icon,
/// styled like the other form fields.
class FormPickerTile extends StatelessWidget {
  final String value;
  final bool isPlaceholder;
  final IconData icon;
  final VoidCallback onTap;
  final String? errorText;
  final VoidCallback? onClear;
  final LifeFlowScreenColors colors;

  const FormPickerTile({
    super.key,
    required this.value,
    required this.onTap,
    required this.colors,
    this.icon = Icons.calendar_today_rounded,
    this.isPlaceholder = false,
    this.errorText,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasError = errorText != null;
    final muted = theme.textTheme.bodySmall?.color;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: colors.elevatedCard,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: hasError
                      ? theme.colorScheme.error
                      : theme.dividerColor,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: hasError
                        ? theme.colorScheme.error
                        : theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      value,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: isPlaceholder
                            ? FontWeight.w400
                            : FontWeight.w600,
                        color: isPlaceholder ? muted : null,
                      ),
                    ),
                  ),
                  if (onClear != null)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close_rounded, size: 18),
                      tooltip: 'Clear',
                      onPressed: onClear,
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Icon(Icons.chevron_right_rounded, color: muted),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(left: 14, top: 6),
            child: Text(
              errorText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}

/// A [FormSection]-style card without a header, for content that brings
/// its own (e.g. an ExpansionTile).
class FormCard extends StatelessWidget {
  final Widget child;
  final LifeFlowScreenColors colors;

  const FormCard({super.key, required this.child, required this.colors});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.10 : 0.03),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}
