import 'package:flutter/material.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = LifeFlowScreenTheme.services(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Privacy Policy'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PolicyHeaderCard(
              title: 'LifeFlow Privacy Policy',
              subtitle:
                  'Last Updated: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
              colors: colors,
              isDark: isDark,
            ),
            const SizedBox(height: 16),

            _PolicySectionCard(
              title: 'Introduction',
              content:
                  'LifeFlow ("we," "our," or "us") is committed to protecting your privacy. This Privacy Policy explains how we collect, use, disclose, and safeguard your information when you use our mobile application.',
              colors: colors,
              isDark: isDark,
            ),
            _PolicySectionCard(
              title: 'Information We Collect',
              content:
                  'We collect information that you provide directly to us:\n\n'
                  '• Financial Data: Income, expenses, bills, and transaction details\n'
                  '• Personal Data: Categories, notes, and preferences you create\n'
                  '• Task Data: Tasks, due dates, and completion status\n'
                  '• Service Records: Asset maintenance history and schedules\n'
                  '• App Usage: Settings, preferences, and app interactions\n\n'
                  'All data is stored locally on your device by default.',
              colors: colors,
              isDark: isDark,
            ),
            _PolicySectionCard(
              title: 'How We Use Your Information',
              content:
                  'We use the information we collect to:\n\n'
                  '• Provide and maintain the app\'s functionality\n'
                  '• Track your income, expenses, bills, and tasks\n'
                  '• Send you notifications and reminders\n'
                  '• Generate reports and insights\n'
                  '• Improve and optimize the app experience\n'
                  '• Provide customer support',
              colors: colors,
              isDark: isDark,
            ),
            _PolicySectionCard(
              title: 'Data Storage and Security',
              content:
                  '• Local Storage: Your data is stored locally on your device using encrypted database (Isar)\n'
                  '• App Lock: Optional PIN or biometric protection\n'
                  '• No Cloud Default: Data stays on your device unless you enable cloud sync (future feature)\n'
                  '• Encryption: All sensitive data is encrypted at rest\n'
                  '• No Third-Party Sharing: We do not sell or share your data with third parties',
              colors: colors,
              isDark: isDark,
            ),
            _PolicySectionCard(
              title: 'Your Rights',
              content:
                  'You have the right to:\n\n'
                  '• Access your data at any time\n'
                  '• Export your data (CSV/JSON format)\n'
                  '• Delete your data (uninstall app removes all data)\n'
                  '• Opt-out of notifications\n'
                  '• Control app permissions',
              colors: colors,
              isDark: isDark,
            ),
            _PolicySectionCard(
              title: 'Permissions We Request',
              content:
                  '• Notifications: To send bill and task reminders\n'
                  '• Biometric (Optional): For app lock security\n'
                  '• Microphone (Optional): Only while you tap the mic button to '
                  'dictate a note, title, or description into a text field. '
                  'The microphone is never used in the background.\n'
                  '• Storage (Future): For receipt photo storage\n'
                  '• Camera (Future): For receipt scanning (OCR feature)\n\n'
                  'You can manage permissions in your device settings.',
              colors: colors,
              isDark: isDark,
            ),
            _PolicySectionCard(
              title: 'Voice Input',
              content:
                  'When you use the mic button to dictate text, your speech is '
                  'converted to text by your device\'s own speech-recognition '
                  'service:\n\n'
                  '• On phones that support on-device recognition, the audio '
                  'never leaves your device.\n'
                  '• On other phones, the operating system may send the audio '
                  'to its speech service (e.g. Google or Apple) to transcribe '
                  'it, under that provider\'s privacy policy. LifeFlow does not '
                  'choose or control this.\n'
                  '• LifeFlow only receives the finished text. We do not record, '
                  'store, or transmit audio ourselves.',
              colors: colors,
              isDark: isDark,
            ),
            _PolicySectionCard(
              title: 'Data Retention',
              content:
                  '• Your data is retained locally on your device\n'
                  '• Data persists until you delete it or uninstall the app\n'
                  '• No automatic data deletion\n'
                  '• You control your data completely',
              colors: colors,
              isDark: isDark,
            ),
            _PolicySectionCard(
              title: 'Children\'s Privacy',
              content:
                  'LifeFlow is not intended for children under 13. We do not knowingly collect personal information from children under 13.',
              colors: colors,
              isDark: isDark,
            ),
            _PolicySectionCard(
              title: 'Changes to This Policy',
              content:
                  'We may update this Privacy Policy from time to time. Changes will be posted within the app, and the "Last Updated" date will be revised.',
              colors: colors,
              isDark: isDark,
            ),
            _PolicySectionCard(
              title: 'Contact Us',
              content:
                  'If you have questions about this Privacy Policy, please contact us at:\n\n'
                  'Email: support@watermelon.team\n'
                  'Website: https://watermelon.team/',
              colors: colors,
              isDark: isDark,
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: primary.withValues(alpha: 0.22),
                  width: 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.shield_outlined, color: primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'LifeFlow is designed with privacy first. Your financial data stays on your device unless you explicitly enable a future sync feature.',
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _PolicyHeaderCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final LifeFlowScreenColors colors;
  final bool isDark;

  const _PolicyHeaderCard({
    required this.title,
    required this.subtitle,
    required this.colors,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.12 : 0.03),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _PolicySectionCard extends StatelessWidget {
  final String title;
  final String content;
  final LifeFlowScreenColors colors;
  final bool isDark;

  const _PolicySectionCard({
    required this.title,
    required this.content,
    required this.colors,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              content,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}
