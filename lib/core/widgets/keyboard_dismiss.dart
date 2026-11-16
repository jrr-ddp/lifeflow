import 'package:flutter/widgets.dart';

/// App-wide keyboard behaviour:
///
/// * Tapping anywhere that isn't a field or a button closes the keyboard
///   and lets go of the text box.
/// * When the keyboard is closed some other way (the keyboard's own hide
///   key, the back gesture) the text box is let go too. Otherwise the field
///   stays focused and the page can keep its with-keyboard height, leaving
///   an empty band where the keyboard was.
class KeyboardDismiss extends StatefulWidget {
  final Widget child;

  const KeyboardDismiss({super.key, required this.child});

  @override
  State<KeyboardDismiss> createState() => _KeyboardDismissState();
}

class _KeyboardDismissState extends State<KeyboardDismiss>
    with WidgetsBindingObserver {
  double _lastInset = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) return;
    final inset = views.first.viewInsets.bottom;
    final closed = _lastInset > 0 && inset == 0;
    _lastInset = inset;
    if (!closed) return;
    final focus = FocusManager.instance.primaryFocus;
    // Only a focused text field: leave buttons / list focus alone.
    final isTextField =
        focus?.context?.findAncestorStateOfType<EditableTextState>() != null;
    if (isTextField) focus!.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: widget.child,
    );
  }
}
