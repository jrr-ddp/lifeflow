import 'package:flutter/material.dart';

import '../../core/platform/platform_info.dart';
import 'legal_document_screen.dart';
import 'support_links.dart';

bool get _ios => PlatformInfo.isIOS;

/// The Privacy Policy. Change [privacyPolicy.updated] whenever the meaning
/// of the text changes.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      LegalDocumentScreen(document: privacyPolicy);
}

final privacyPolicy = LegalDocument(
  kicker: 'PRIVACY POLICY',
  title: 'Privacy Policy',
  headline: 'Your records stay on your phone',
  icon: Icons.shield_outlined,
  updated: DateTime(2026, 11, 14),
  glance: const [
    (
      Icons.phone_android_rounded,
      'Your money, bills, tasks and services are saved on your phone. We '
          'have no copy on our servers.',
    ),
    (
      Icons.money_off_rounded,
      'We never sell your data, and LifeFlow shows no ads.',
    ),
    (
      Icons.bug_report_outlined,
      'Crash reports and basic usage stats help us fix problems. They '
          'don\'t include your records.',
    ),
    (
      Icons.lock_outline_rounded,
      'A PIN (and fingerprint, if you choose) keeps the app private.',
    ),
  ],
  // Not const: a few lines name the phone's own system and store (an iPhone
  // build must not mention Android or Google Play).
  sections: [
    const LegalSection(
      icon: Icons.waving_hand_outlined,
      title: 'Who we are',
      body: [
        'LifeFlow is made by WaterMelon ("we", "us"). This policy explains '
            'what the app keeps on your phone, what leaves your phone and '
            'why, and the choices you have.',
      ],
    ),
    LegalSection(
      icon: Icons.phone_android_rounded,
      title: 'What stays on your phone',
      body: [
        'Everything you enter is saved in the app\'s private storage on '
            'your phone:',
        '• Money: transactions, accounts (including the last 4 digits if '
            'you add them), transfers, categories and recurring entries',
        '• Bills and tasks: titles, amounts, due dates and reminders',
        '• Services: your assets and their service history',
        '• Settings: currency, theme, reminders and app lock choices',
        'Other apps can\'t read this storage, and we don\'t upload it '
            'anywhere. Your PIN is kept in ${_ios ? 'the iPhone Keychain' : 'Android\'s secure storage'}. The '
            'records themselves are protected by ${_ios ? 'iOS' : 'Android'} and by the app '
            'lock, so keep your phone locked too.',
      ],
    ),
    LegalSection(
      icon: Icons.cloud_upload_outlined,
      title: 'What leaves your phone',
      body: [
        'A small amount of information is sent to services that help us '
            'run the app:',
        '• Crash reports (Google Firebase Crashlytics): when something '
            'goes wrong, the app sends the error details, the app version '
            'and basic device info such as model and ${_ios ? 'iOS' : 'Android'} version.',
        '• Usage statistics (Google Firebase Analytics): standard events '
            'such as app opens and session length, with device info and a '
            'random app-instance ID.',
        _ios
            ? '• Purchases (Apple App Store and RevenueCat): if you buy '
                  'Premium, Apple takes the payment and RevenueCat confirms '
                  'that Premium is active using an anonymous ID. We never see '
                  'your card details.'
            : '• Purchases (Google Play and RevenueCat): if you buy Premium, '
                  'Google Play takes the payment and RevenueCat confirms that '
                  'Premium is active using an anonymous ID. We never see your '
                  'card details.',
        'We don\'t add your transactions, amounts, notes, account names '
            'or other records to any of these.',
      ],
    ),
    LegalSection(
      icon: Icons.mic_none_rounded,
      title: 'Voice input',
      body: [
        'When you tap the mic button to dictate text, your phone\'s own '
            'speech service turns your voice into text:',
        '• On phones that support on-device recognition, the audio never '
            'leaves your phone.',
        _ios
            ? '• Otherwise, iOS may send the audio to Apple\'s speech '
                  'service to transcribe it, under Apple\'s privacy policy. '
                  'LifeFlow doesn\'t choose or control this.'
            : '• On other phones, Android may send the audio to its speech '
                  'service (for example Google) to transcribe it, under that '
                  'provider\'s privacy policy. LifeFlow doesn\'t choose or control '
                  'this.',
        '• LifeFlow only receives the finished text. We don\'t record, '
            'store or send audio ourselves.',
      ],
    ),
    LegalSection(
      icon: Icons.tune_rounded,
      title: 'How we use information',
      body: [
        '• To run the app\'s features and show your reports',
        '• To show bill, task and service reminders (scheduled on your '
            'phone)',
        '• To find and fix crashes',
        '• To understand which features are used, so we improve the right '
            'things',
        '• To check whether Premium is active',
      ],
    ),
    LegalSection(
      icon: Icons.save_alt_rounded,
      title: 'Backups and exports',
      body: [
        'Backup files (.json) and CSV exports are created on your phone '
            'only when you ask, and go only where you send or save them.',
        'These files are not encrypted. Anyone who has the file can read '
            'it, so keep it somewhere safe and only restore backups you '
            'trust.',
      ],
    ),
    LegalSection(
      icon: Icons.verified_user_outlined,
      title: 'Permissions',
      body: [
        '• Notifications: bill, task and service reminders',
        '• Alarms and reminders: so reminders arrive on time',
        '• Run at start-up: to set reminders again after the phone '
            'restarts',
        '• Fingerprint (optional): to unlock the app',
        '• Microphone (optional): only while you tap the mic button. '
            'Never in the background.',
        '• Internet: crash reports, usage statistics and purchases',
        'You can change permissions at any time in your phone\'s settings.',
      ],
    ),
    LegalSection(
      icon: Icons.how_to_reg_outlined,
      title: 'Your choices',
      body: [
        '• View, edit or delete any record in the app',
        '• Export your data as CSV, or create a full backup',
        '• Delete everything with Settings → Clear All Data, or by '
            'uninstalling the app',
        '• Turn reminders off in Settings or in your phone\'s settings',
        '• Email us to ask about crash or usage data linked to your device',
      ],
    ),
    LegalSection(
      icon: Icons.history_rounded,
      title: 'How long data is kept',
      body: [
        'Your records stay on your phone until you delete them or '
            'uninstall the app. There is no automatic deletion.',
        'Crash reports and usage statistics are kept by Google for a '
            'limited time under Firebase\'s retention settings, then '
            'deleted.',
      ],
    ),
    LegalSection(
      icon: Icons.child_care_rounded,
      title: 'Children',
      body: [
        'LifeFlow is not meant for children under 13, and we don\'t '
            'knowingly collect information from them.',
      ],
    ),
    LegalSection(
      icon: Icons.update_rounded,
      title: 'Changes to this policy',
      body: [
        'If we change this policy, we\'ll update the date at the top. '
            'Important changes will also be shown in the app.',
      ],
    ),
    LegalSection(
      icon: Icons.mail_outline_rounded,
      title: 'Contact us',
      body: ['Email: $kSupportEmail', 'Website: $kCompanyWebsite'],
    ),
  ],
);
