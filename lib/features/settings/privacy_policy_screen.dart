import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Policy')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'LifeFlow Privacy Policy',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Last Updated: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),

            _buildSection(
              'Introduction',
              'LifeFlow ("we," "our," or "us") is committed to protecting your privacy. This Privacy Policy explains how we collect, use, disclose, and safeguard your information when you use our mobile application.',
            ),

            _buildSection(
              'Information We Collect',
              '''We collect information that you provide directly to us:

• Financial Data: Income, expenses, bills, and transaction details
• Personal Data: Categories, notes, and preferences you create
• Task Data: Tasks, due dates, and completion status
• Service Records: Asset maintenance history and schedules
• App Usage: Settings, preferences, and app interactions

All data is stored locally on your device by default.''',
            ),

            _buildSection(
              'How We Use Your Information',
              '''We use the information we collect to:

• Provide and maintain the app's functionality
• Track your income, expenses, bills, and tasks
• Send you notifications and reminders
• Generate reports and insights
• Improve and optimize the app experience
• Provide customer support''',
            ),

            _buildSection(
              'Data Storage and Security',
              '''• Local Storage: Your data is stored locally on your device using encrypted database (Isar)
• App Lock: Optional PIN or biometric protection
• No Cloud Default: Data stays on your device unless you enable cloud sync (future feature)
• Encryption: All sensitive data is encrypted at rest
• No Third-Party Sharing: We do not sell or share your data with third parties''',
            ),

            _buildSection('Your Rights', '''You have the right to:

• Access your data at any time
• Export your data (CSV/JSON format)
• Delete your data (uninstall app removes all data)
• Opt-out of notifications
• Control app permissions'''),

            _buildSection(
              'Permissions We Request',
              '''• Notifications: To send bill and task reminders
• Biometric (Optional): For app lock security
• Storage (Future): For receipt photo storage
• Camera (Future): For receipt scanning (OCR feature)

You can manage permissions in your device settings.''',
            ),

            _buildSection(
              'Data Retention',
              '''• Your data is retained locally on your device
• Data persists until you delete it or uninstall the app
• No automatic data deletion
• You control your data completely''',
            ),

            _buildSection(
              'Children\'s Privacy',
              'LifeFlow is not intended for children under 13. We do not knowingly collect personal information from children under 13.',
            ),

            _buildSection(
              'Changes to This Policy',
              'We may update this Privacy Policy from time to time. Changes will be posted within the app, and the "Last Updated" date will be revised.',
            ),

            _buildSection(
              'Contact Us',
              '''If you have questions about this Privacy Policy, please contact us at:

Email: support@lifeflow.app
Website: www.lifeflow.app''',
            ),

            const SizedBox(height: 32),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.shield, color: Colors.blue),
                      SizedBox(width: 8),
                      Text(
                        'Your Privacy Matters',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'LifeFlow is designed with privacy first. Your financial data never leaves your device unless you explicitly enable cloud sync.',
                    style: TextStyle(fontSize: 14, color: Colors.grey[800]),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(content, style: const TextStyle(fontSize: 14, height: 1.6)),
        ],
      ),
    );
  }
}
