import 'package:flutter/material.dart';

import '../../core/platform/platform_info.dart';
import 'legal_document_screen.dart';
import 'support_links.dart';

bool get _ios => PlatformInfo.isIOS;

/// The Terms of Service. Change [termsOfService.updated] whenever the
/// meaning of the text changes.
class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      LegalDocumentScreen(document: termsOfService);
}

final termsOfService = LegalDocument(
  kicker: 'TERMS OF SERVICE',
  title: 'Terms of Service',
  headline: 'The rules for using LifeFlow',
  icon: Icons.gavel_rounded,
  updated: DateTime(2026, 11, 14),
  // Not const: the store name follows the phone (an iPhone build must not
  // mention Google Play).
  glance: [
    const (
      Icons.lightbulb_outline_rounded,
      'LifeFlow helps you track your money and life. It is not financial '
          'advice.',
    ),
    const (
      Icons.backup_outlined,
      'Your data is yours and lives on your phone. Back it up, because we '
          'can\'t recover it for you.',
    ),
    (
      Icons.workspace_premium_outlined,
      'Premium is optional and billed through ${PlatformInfo.storeName}. '
          'You can cancel there at any time.',
    ),
    const (
      Icons.balance_rounded,
      'The laws of the United Arab Emirates apply.',
    ),
  ],
  footnote:
      'LifeFlow is a personal tracking tool, not a substitute for '
      'professional financial advice. For important decisions, talk to a '
      'qualified adviser.',
  sections: [
    const LegalSection(
      icon: Icons.handshake_outlined,
      title: 'Accepting these terms',
      body: [
        'By installing or using LifeFlow ("the App"), made by WaterMelon '
            '("we", "us"), you agree to these Terms. If you don\'t agree, '
            'please don\'t use the App.',
      ],
    ),
    LegalSection(
      icon: Icons.apps_rounded,
      title: 'What LifeFlow does',
      body: [
        '• Track income, expenses, accounts and transfers',
        '• Manage bills with reminders',
        '• Organise tasks and to-dos',
        '• Track services and maintenance for your assets',
        '• Show reports and set up recurring entries',
        'The App is for your personal use and is provided "as is".',
      ],
    ),
    LegalSection(
      icon: Icons.person_outline_rounded,
      title: 'Your responsibilities',
      body: [
        '• Keep your phone and your app PIN secure',
        '• Back up your data regularly',
        '• Use the App lawfully',
        '• Don\'t try to copy, reverse engineer or modify the App',
      ],
    ),
    LegalSection(
      icon: Icons.folder_shared_outlined,
      title: 'Your data',
      body: [
        '• You own everything you enter in the App',
        '• It is stored on your phone. We don\'t have a copy, so we can\'t '
            'restore it if your phone is lost or the App is uninstalled',
        '• The Privacy Policy explains what information leaves your phone',
      ],
    ),
    LegalSection(
      icon: Icons.workspace_premium_outlined,
      title: 'Premium',
      body: [
        'LifeFlow is free to use. Premium unlocks extra features and is '
            'sold as a monthly or yearly subscription, or a one-time '
            'lifetime purchase.',
        _ios
            ? '• Payment: handled by Apple through the App Store with your '
                  'Apple ID'
            : '• Payment: handled by Google Play with your Google account',
        '• Renewal: subscriptions renew automatically until you cancel in '
            '${PlatformInfo.storeName}. Premium stays active until the end '
            'of the period you paid for',
        _ios
            ? '• Refunds: requested from Apple, under Apple\'s refund policy'
            : '• Refunds: follow Google Play\'s refund policy',
        '• Promo codes: may give Premium for a limited time, as stated '
            'with the code',
        'Prices are shown in the App before you buy.',
      ],
    ),
    LegalSection(
      icon: Icons.copyright_rounded,
      title: 'Ownership',
      body: [
        'The App, its design and the LifeFlow name and logo belong to '
            'WaterMelon. You get a personal, non-exclusive licence to use '
            'the App. You may not copy, sell or redistribute it.',
      ],
    ),
    LegalSection(
      icon: Icons.report_gmailerrorred_rounded,
      title: 'No warranty',
      body: [
        'THE APP IS PROVIDED "AS IS", WITHOUT WARRANTIES OF ANY KIND.',
        '• We don\'t promise the App will always be free of errors',
        '• Totals, reports and reminders are for information only. Check '
            'important figures yourself',
        '• Financial decisions you make are your own responsibility',
      ],
    ),
    LegalSection(
      icon: Icons.shield_moon_outlined,
      title: 'Limitation of liability',
      body: [
        'TO THE MAXIMUM EXTENT PERMITTED BY LAW:',
        '• We are not liable for indirect, incidental or consequential '
            'damages, including lost data or missed payments',
        '• Our total liability is limited to the amount you paid for the '
            'App, if any',
      ],
    ),
    LegalSection(
      icon: Icons.hub_outlined,
      title: 'Third-party services',
      body: [
        'The App uses ${_ios ? 'the Apple App Store' : 'Google Play'} '
            '(purchases), RevenueCat (Premium status) '
            'and Google Firebase (crash reports and usage statistics). '
            'Their own terms apply to those services, and we aren\'t '
            'responsible for their outages.',
      ],
    ),
    LegalSection(
      icon: Icons.update_rounded,
      title: 'Changes and ending use',
      body: [
        '• We may update the App and these Terms. We\'ll change the date '
            'at the top, and important changes will be shown in the App',
        '• Using the App after a change means you accept the new Terms',
        '• You can stop using the App at any time. Uninstalling it deletes '
            'your data from the phone',
        '• We may stop offering the App. If we do, we\'ll try to give you '
            'time to export your data',
      ],
    ),
    LegalSection(
      icon: Icons.balance_rounded,
      title: 'Governing law',
      body: [
        'These Terms are governed by the laws of the United Arab Emirates, '
            'without regard to conflict-of-law rules.',
      ],
    ),
    LegalSection(
      icon: Icons.mail_outline_rounded,
      title: 'Contact us',
      body: ['Email: $kSupportEmail', 'Website: $kCompanyWebsite'],
    ),
  ],
);
