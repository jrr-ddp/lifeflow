import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../core/widgets/motion.dart';
import '../accounts/widgets/account_card.dart' show BankCardSurface;
import 'support_links.dart';

/// One numbered part of a [LegalDocument]. Each entry in [body] is a
/// paragraph; entries starting with "• " are drawn as bullet rows.
class LegalSection {
  final IconData icon;
  final String title;
  final List<String> body;

  const LegalSection({
    required this.icon,
    required this.title,
    required this.body,
  });
}

/// Privacy Policy / Terms content, shown by [LegalDocumentScreen].
class LegalDocument {
  /// Small caps label on the hero card, e.g. "PRIVACY POLICY".
  final String kicker;

  /// App-bar title.
  final String title;

  /// Big friendly line on the hero card.
  final String headline;
  final IconData icon;

  /// Fixed date of the last real change to the text.
  final DateTime updated;

  /// Plain-language summary rows shown before the full text.
  final List<(IconData, String)> glance;
  final List<LegalSection> sections;

  /// Optional highlighted note at the end.
  final String? footnote;

  const LegalDocument({
    required this.kicker,
    required this.title,
    required this.headline,
    required this.icon,
    required this.updated,
    required this.glance,
    required this.sections,
    this.footnote,
  });

  int get wordCount {
    var words = 0;
    for (final s in sections) {
      for (final p in s.body) {
        words += p.split(RegExp(r'\s+')).length;
      }
    }
    return words;
  }

  /// Reading time at ~200 words a minute, at least 1.
  int get readMinutes => (wordCount / 200).ceil().clamp(1, 99);
}

/// Shared reader for legal documents: brand hero, "In short" summary,
/// tappable contents, numbered section cards and a contact card.
class LegalDocumentScreen extends StatefulWidget {
  final LegalDocument document;

  const LegalDocumentScreen({super.key, required this.document});

  @override
  State<LegalDocumentScreen> createState() => _LegalDocumentScreenState();
}

class _LegalDocumentScreenState extends State<LegalDocumentScreen> {
  late final List<GlobalKey> _sectionKeys = [
    for (final _ in widget.document.sections) GlobalKey(),
  ];

  void _jumpTo(int index) {
    HapticFeedback.selectionClick();
    final ctx = _sectionKeys[index].currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: LifeFlowMotion.enabled(context)
          ? const Duration(milliseconds: 450)
          : Duration.zero,
      curve: Curves.easeOutCubic,
      alignment: 0.02,
    );
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.document;
    final colors = LifeFlowScreenTheme.services(context);
    final accent = LifeFlowPalette.brandEndOf(context);

    // A Column (not a lazy list) so every section has a context to jump to.
    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(doc.title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EntranceMotion(
              style: EntranceStyle.flip,
              child: _LegalHero(document: doc),
            ),
            const SizedBox(height: 14),
            EntranceMotion(
              index: 1,
              child: _Card(
                colors: colors,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CardTitle(
                      icon: Icons.bolt_rounded,
                      text: 'In short',
                      accent: accent,
                    ),
                    const SizedBox(height: 12),
                    for (final (icon, text) in doc.glance)
                      _GlanceRow(icon: icon, text: text, accent: accent),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            EntranceMotion(
              index: 2,
              child: _Card(
                colors: colors,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CardTitle(
                      icon: Icons.format_list_numbered_rounded,
                      text: 'Contents',
                      accent: accent,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < doc.sections.length; i++)
                          ActionChip(
                            avatar: CircleAvatar(
                              backgroundColor: accent.withValues(alpha: 0.15),
                              child: Text(
                                '${i + 1}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: accent,
                                ),
                              ),
                            ),
                            label: Text(doc.sections[i].title),
                            onPressed: () => _jumpTo(i),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < doc.sections.length; i++)
              KeyedSubtree(
                key: _sectionKeys[i],
                child: EntranceMotion(
                  index: 3 + i,
                  child: _SectionCard(
                    number: i + 1,
                    section: doc.sections[i],
                    colors: colors,
                    accent: accent,
                  ),
                ),
              ),
            if (doc.footnote != null) ...[
              const SizedBox(height: 2),
              _Footnote(text: doc.footnote!, accent: accent),
            ],
            const SizedBox(height: 14),
            _ContactCard(colors: colors, accent: accent, subject: doc.title),
          ],
        ),
      ),
    );
  }
}

class _LegalHero extends StatelessWidget {
  final LegalDocument document;

  const _LegalHero({required this.document});

  @override
  Widget build(BuildContext context) {
    const white70 = Color(0xB3FFFFFF);
    final updated = DateFormat('d MMM y').format(document.updated);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: BankCardSurface(
        colors: [
          LifeFlowPalette.brandStartOf(context),
          LifeFlowPalette.brandEndOf(context),
        ],
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    document.kicker,
                    style: const TextStyle(
                      color: white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    document.headline,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _HeroPill(
                        icon: Icons.event_rounded,
                        text: 'Updated $updated',
                      ),
                      _HeroPill(
                        icon: Icons.schedule_rounded,
                        text: '${document.readMinutes} min read',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(document.icon, color: Colors.white, size: 26),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _HeroPill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final LifeFlowScreenColors colors;
  final Widget child;

  const _Card({required this.colors, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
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
      child: child,
    );
  }
}

class _CardTitle extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color accent;

  const _CardTitle({
    required this.icon,
    required this.text,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: accent),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _GlanceRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color accent;

  const _GlanceRow({
    required this.icon,
    required this.text,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(
                text,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(height: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final int number;
  final LegalSection section;
  final LifeFlowScreenColors colors;
  final Color accent;

  const _SectionCard({
    required this.number,
    required this.section,
    required this.colors,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bodyStyle = theme.textTheme.bodyMedium?.copyWith(height: 1.55);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _Card(
        colors: colors,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: LifeFlowPalette.brandGradientOf(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(section.icon, size: 19, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '$number. ${section.title}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final p in section.body)
              if (p.startsWith('• '))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6, left: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 8, right: 10),
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _RichLine(
                          text: p.substring(2),
                          style: bodyStyle,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _RichLine(text: p, style: bodyStyle),
                ),
          ],
        ),
      ),
    );
  }
}

/// Text where a leading "Label:" is bold, e.g. "Crash reports: …".
class _RichLine extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const _RichLine({required this.text, this.style});

  @override
  Widget build(BuildContext context) {
    final colon = text.indexOf(': ');
    if (colon <= 0 || colon > 40) return Text(text, style: style);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(
            text: text.substring(0, colon + 1),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(text: text.substring(colon + 1)),
        ],
      ),
    );
  }
}

class _Footnote extends StatelessWidget {
  final String text;
  final Color accent;

  const _Footnote({required this.text, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: accent.withValues(alpha: 0.24)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  final LifeFlowScreenColors colors;
  final Color accent;
  final String subject;

  const _ContactCard({
    required this.colors,
    required this.accent,
    required this.subject,
  });

  @override
  Widget build(BuildContext context) {
    return _Card(
      colors: colors,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            icon: Icons.support_agent_rounded,
            text: 'Questions?',
            accent: accent,
          ),
          const SizedBox(height: 6),
          Text(
            'Email us about anything in this document.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: () =>
                openSupportEmail(context, subject: 'LifeFlow – $subject'),
            icon: const Icon(Icons.mail_outline_rounded),
            label: const Text(kSupportEmail),
          ),
        ],
      ),
    );
  }
}
