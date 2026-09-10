import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../text_suggestions/suggestion_providers.dart';
import '../text_suggestions/suggestion_ranking.dart';

/// A [TextFormField] with two optional extras that layer on the same field:
///
/// * **Autocomplete** from the user's own past entries — pass [suggestionField].
///   Suggestions are read from the local database, ranked by frequency then
///   recency, matched "contains", and shown in a dropdown as the user types.
/// * **Voice input** — a mic button in the field ([enableVoice], default on).
///   Uses the device speech recogniser (on-device where the OS supports it,
///   otherwise the OS falls back to its cloud recogniser). Dictated text is
///   inserted at the caret.
///
/// Everything else is a straight pass-through to [TextFormField].
class SmartTextField extends ConsumerStatefulWidget {
  const SmartTextField({
    super.key,
    required this.controller,
    this.suggestionField,
    this.enableVoice = true,
    this.decoration,
    this.validator,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.sentences,
    this.textInputAction,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.onChanged,
    this.onFieldSubmitted,
    this.focusNode,
    this.enabled = true,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final SuggestionField? suggestionField;
  final bool enableVoice;
  final InputDecoration? decoration;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final FocusNode? focusNode;
  final bool enabled;
  final bool autofocus;

  @override
  ConsumerState<SmartTextField> createState() => _SmartTextFieldState();
}

class _SmartTextFieldState extends ConsumerState<SmartTextField> {
  FocusNode? _ownFocusNode;
  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  stt.SpeechToText? _speech;
  bool _speechInitialised = false;
  bool _speechAvailable = false;
  bool _listening = false;

  // Where dictation should be spliced into the text.
  String _textBeforeDictation = '';
  int _selStart = 0;
  int _selEnd = 0;

  double _fieldWidth = 0;

  @override
  void dispose() {
    _speech?.cancel();
    _ownFocusNode?.dispose();
    super.dispose();
  }

  // ── Voice ──────────────────────────────────────────────────────────────

  Future<void> _toggleListening() async {
    final speech = _speech ??= stt.SpeechToText();

    if (_listening) {
      await speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }

    if (!_speechInitialised) {
      _speechAvailable = await speech.initialize(
        onStatus: _onSpeechStatus,
        onError: (_) {
          if (mounted) setState(() => _listening = false);
        },
      );
      _speechInitialised = true;
    }

    if (!_speechAvailable) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Voice input isn\'t available. Check the microphone permission '
              'in your phone settings.',
            ),
          ),
        );
      }
      return;
    }

    final sel = widget.controller.selection;
    _textBeforeDictation = widget.controller.text;
    _selStart = sel.isValid ? sel.start : _textBeforeDictation.length;
    _selEnd = sel.isValid ? sel.end : _textBeforeDictation.length;

    setState(() => _listening = true);
    await speech.listen(
      onResult: _onSpeechResult,
      listenOptions: stt.SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        onDevice: false,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
      ),
    );
  }

  void _onSpeechStatus(String status) {
    if (!mounted) return;
    if (status == 'done' || status == 'notListening') {
      setState(() => _listening = false);
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    final spoken = result.recognizedWords.trim();
    final before = _textBeforeDictation.substring(0, _selStart);
    final after = _textBeforeDictation.substring(_selEnd);
    final needsSpace =
        spoken.isNotEmpty && before.isNotEmpty && !before.endsWith(' ');
    final inserted = (needsSpace ? ' ' : '') + spoken;
    final newText = before + inserted + after;
    final caret = (before + inserted).length;

    widget.controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: caret),
    );
    widget.onChanged?.call(newText);

    if (result.finalResult && mounted) {
      setState(() => _listening = false);
    }
  }

  // ── Field ──────────────────────────────────────────────────────────────

  InputDecoration _decoration() {
    final base = widget.decoration ?? const InputDecoration();
    if (!widget.enableVoice) return base;
    return base.copyWith(
      helperText: _listening ? 'Listening…' : base.helperText,
      suffixIcon: _MicButton(
        listening: _listening,
        onTap: widget.enabled ? _toggleListening : null,
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    FocusNode focusNode,
    VoidCallback onFieldSubmitted,
  ) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      decoration: _decoration(),
      validator: widget.validator,
      keyboardType: widget.keyboardType,
      textCapitalization: widget.textCapitalization,
      textInputAction: widget.textInputAction,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      maxLength: widget.maxLength,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      onChanged: widget.onChanged,
      onFieldSubmitted: (_) => onFieldSubmitted(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final field = widget.suggestionField;
    if (field == null) {
      return _field(
        widget.controller,
        _focusNode,
        () => widget.onFieldSubmitted?.call(widget.controller.text),
      );
    }

    final samples =
        ref.watch(fieldSuggestionSamplesProvider(field)).valueOrNull ??
        const <SuggestionSample>[];

    return LayoutBuilder(
      builder: (context, constraints) {
        _fieldWidth = constraints.maxWidth;
        return RawAutocomplete<String>(
          textEditingController: widget.controller,
          focusNode: _focusNode,
          optionsBuilder: (value) {
            if (value.text.trim().isEmpty) {
              return const Iterable<String>.empty();
            }
            return rankSuggestions(samples, query: value.text);
          },
          onSelected: (selection) {
            widget.controller.selection = TextSelection.collapsed(
              offset: selection.length,
            );
            widget.onChanged?.call(selection);
          },
          fieldViewBuilder:
              (context, controller, focusNode, onFieldSubmitted) =>
                  _field(controller, focusNode, onFieldSubmitted),
          optionsViewBuilder: (context, onSelected, options) => Align(
            alignment: Alignment.topLeft,
            child: _SuggestionList(
              width: _fieldWidth,
              options: options.toList(growable: false),
              onSelected: onSelected,
            ),
          ),
        );
      },
    );
  }
}

class _SuggestionList extends StatelessWidget {
  const _SuggestionList({
    required this.width,
    required this.options,
    required this.onSelected,
  });

  final double width;
  final List<String> options;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: 240,
            maxWidth: width == 0 ? double.infinity : width,
          ),
          child: ListView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            itemCount: options.length,
            itemBuilder: (context, i) {
              final option = options[i];
              return InkWell(
                onTap: () => onSelected(option),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.history,
                        size: 16,
                        color: Theme.of(context).textTheme.bodySmall?.color,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          option,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MicButton extends StatefulWidget {
  const _MicButton({required this.listening, required this.onTap});

  final bool listening;
  final VoidCallback? onTap;

  @override
  State<_MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<_MicButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    // Touch _pulse so the late field is always constructed while this State is
    // mounted — never lazily during dispose().
    _pulse.value = 0;
    if (widget.listening) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_MicButton old) {
    super.didUpdateWidget(old);
    if (widget.listening && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.listening && _pulse.isAnimating) {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final listening = widget.listening;
    final color = listening
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).iconTheme.color;

    return IconButton(
      onPressed: widget.onTap,
      tooltip: listening ? 'Stop dictation' : 'Dictate',
      icon: ScaleTransition(
        scale: listening
            ? Tween<double>(begin: 1, end: 1.25).animate(_pulse)
            : const AlwaysStoppedAnimation(1),
        child: Icon(listening ? Icons.mic : Icons.mic_none, color: color),
      ),
    );
  }
}
