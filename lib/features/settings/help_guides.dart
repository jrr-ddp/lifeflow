import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/platform/platform_info.dart';
import '../../core/widgets/life_button.dart';

/// Step-by-step visual guides for Help & Support. Each step shows a real
/// screenshot of the app (made with sample data, light theme) with the thing
/// to tap marked by a pulsing ring drawn on top in code. Screenshots live in
/// assets/guides/ and are only loaded when a guide is opened.

// ── Data ────────────────────────────────────────────────────────────────────

/// Where to draw a "tap here" ring, as fractions (0–1) of the screenshot's
/// width and height, so it lands on the same spot at any size.
class GuideSpot {
  final double left;
  final double top;
  final double width;
  final double height;

  /// Fully rounded ends (buttons, chips) instead of a soft rectangle.
  final bool pill;

  const GuideSpot(
    this.left,
    this.top,
    this.width,
    this.height, {
    this.pill = false,
  });
}

class GuideStep {
  final String title;
  final String body;

  /// File name in assets/guides/, without the folder or extension.
  final String image;
  final List<GuideSpot> spots;

  const GuideStep({
    required this.title,
    required this.body,
    required this.image,
    this.spots = const [],
  });

  String get asset => 'assets/guides/$image.jpg';
}

class VisualGuide {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final List<GuideStep> steps;

  /// Shows an Android-only feature (home-screen widget) on Android
  /// screenshots, so iPhone doesn't list it.
  final bool androidOnly;

  const VisualGuide({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.steps,
    this.androidOnly = false,
  });
}

/// The guides for the phone the app is running on.
List<VisualGuide> get platformVisualGuides => PlatformInfo.hasAndroidShortcuts
    ? visualGuides
    : visualGuides.where((g) => !g.androidOnly).toList();

/// Width ÷ height of every guide screenshot (600 × 1197).
const double guideImageAspect = 600 / 1197;

const _green = Color(0xFF16A34A);
const _red = Color(0xFFDC2626);
const _amber = Color(0xFFD97706);
const _purple = Color(0xFF7C3AED);
const _sky = Color(0xFF0284C7);
const _blue = Color(0xFF2563EB);
const _indigo = Color(0xFF4F46E5);
const _teal = Color(0xFF0D9488);

// Spots reused across steps.
const _moneyFab = GuideSpot(0.48, 0.778, 0.475, 0.081, pill: true);
const _servicesAddAsset = GuideSpot(0.855, 0.011, 0.108, 0.056);
const _servicesFab = GuideSpot(0.503, 0.778, 0.45, 0.079, pill: true);
const _servicesMarkDone = GuideSpot(0.065, 0.589, 0.295, 0.04, pill: true);
const _formSave = GuideSpot(0.047, 0.89, 0.906, 0.071, pill: true);

const List<VisualGuide> visualGuides = [
  VisualGuide(
    title: 'Add an expense',
    subtitle: 'Money in and out',
    icon: Icons.account_balance_wallet_rounded,
    color: _green,
    steps: [
      GuideStep(
        title: 'Tap "Add Expense"',
        body:
            'Open the Money tab at the bottom, then tap Add Expense. For '
            'money coming in, open the Income tab first.',
        image: 'money_home',
        spots: [_moneyFab],
      ),
      GuideStep(
        title: 'Amount and category',
        body:
            'Type the amount and pick a category. Tap the currency to use a '
            'different one, or Split to share one payment across categories.',
        image: 'money_add_amount',
        spots: [
          GuideSpot(0.095, 0.236, 0.81, 0.098),
          GuideSpot(0.095, 0.58, 0.81, 0.086),
        ],
      ),
      GuideStep(
        title: 'Account, date — save',
        body:
            'Pick the account it was paid from and the date, add a note if '
            'you like, then tap Save Expense.',
        image: 'money_add_details',
        spots: [_formSave],
      ),
      GuideStep(
        title: 'Same again? One tap',
        body:
            'Quick Add Expense remembers what you added recently — tap + on '
            'one to add it again.',
        image: 'money_home',
        spots: [GuideSpot(0.075, 0.505, 0.46, 0.067)],
      ),
    ],
  ),
  VisualGuide(
    title: 'Accounts & transfers',
    subtitle: 'Bank, card, cash',
    icon: Icons.account_balance_rounded,
    color: _teal,
    steps: [
      GuideStep(
        title: 'Tap "Add Account"',
        body:
            'Open My Accounts from the Money tab (the card button at the top) '
            'or the Dashboard, then tap Add Account.',
        image: 'accounts_home',
        spots: [GuideSpot(0.488, 0.877, 0.465, 0.078, pill: true)],
      ),
      GuideStep(
        title: 'Name it and pick a type',
        body:
            'Bank account, savings, credit card, cash or wallet. The card at '
            'the top shows how it will look.',
        image: 'accounts_add',
        spots: [
          GuideSpot(0.095, 0.47, 0.81, 0.079),
          GuideSpot(0.09, 0.616, 0.68, 0.201),
        ],
      ),
      GuideStep(
        title: 'Currency and opening balance',
        body:
            'Enter what is in the account today. Add the last 4 digits if '
            'you like — never the full number. Then tap Create Account.',
        image: 'accounts_add_balance',
        spots: [
          GuideSpot(0.095, 0.119, 0.81, 0.068),
          GuideSpot(0.095, 0.465, 0.81, 0.076),
        ],
      ),
      GuideStep(
        title: 'Swipe through your accounts',
        body:
            'Each account is a card with its balance. Below it you see this '
            'month\'s money in and out, and where it went.',
        image: 'accounts_home',
        spots: [GuideSpot(0.092, 0.408, 0.817, 0.258)],
      ),
      GuideStep(
        title: 'History: every entry, with balance',
        body:
            'Tap a card or History. Search by category, note or amount, or '
            'show only money in or out. Tap any entry to edit it.',
        image: 'accounts_history',
        spots: [
          GuideSpot(0.047, 0.412, 0.906, 0.066, pill: true),
          GuideSpot(0.055, 0.499, 0.89, 0.059),
        ],
      ),
      GuideStep(
        title: 'Move money between accounts',
        body:
            'Tap Transfer. Tap From or To to change the account, ⇅ to swap '
            'them, and a quick amount to fill it in. Paying a credit card '
            'works the same way.',
        image: 'accounts_transfer',
        spots: [
          GuideSpot(0.092, 0.077, 0.817, 0.232),
          GuideSpot(0.095, 0.553, 0.652, 0.05, pill: true),
        ],
      ),
      GuideStep(
        title: 'Closed an account? Archive it',
        body:
            'Tap ⋯ → Archive Account. Its history is kept. To bring it back, '
            'tap the box button at the top of My Accounts → Restore.',
        image: 'accounts_options',
        spots: [GuideSpot(0.033, 0.792, 0.942, 0.068)],
      ),
    ],
  ),
  VisualGuide(
    title: 'Add and pay a bill',
    subtitle: 'Reminders before due',
    icon: Icons.receipt_long_rounded,
    color: _amber,
    steps: [
      GuideStep(
        title: 'Open Bills and tap "Add Bill"',
        body:
            'Bills shows what is coming up, what is overdue and what is '
            'already paid.',
        image: 'bills_home',
        spots: [GuideSpot(0.592, 0.778, 0.361, 0.081, pill: true)],
      ),
      GuideStep(
        title: 'Name and amount',
        body:
            'Type a name (or tap a suggestion) and the amount. The preview '
            'at the top shows how the bill will look.',
        image: 'bills_form',
        spots: [
          GuideSpot(0.095, 0.419, 0.81, 0.078),
          GuideSpot(0.095, 0.52, 0.81, 0.098),
        ],
      ),
      GuideStep(
        title: 'Due date and how often',
        body:
            'Pick the next due date and how often it repeats. LifeFlow '
            'reminds you before it is due.',
        image: 'bills_schedule',
        spots: [
          GuideSpot(0.095, 0.338, 0.81, 0.075),
          GuideSpot(0.367, 0.48, 0.238, 0.047, pill: true),
        ],
      ),
      GuideStep(
        title: 'Paid it? Tap ✓ or "Mark paid"',
        body:
            'Tap the ✓ next to a bill, or open it and tap Mark paid. A '
            'one-time bill moves to the Paid tab; a repeating bill moves on '
            'to its next due date.',
        image: 'bills_sheet',
        spots: [GuideSpot(0.055, 0.89, 0.89, 0.071, pill: true)],
      ),
    ],
  ),
  VisualGuide(
    title: 'Plan your tasks',
    subtitle: 'To-dos with reminders',
    icon: Icons.task_alt_rounded,
    color: _purple,
    steps: [
      GuideStep(
        title: 'Open Tasks and tap "Add Task"',
        body:
            'Today, Upcoming, Overdue, No date and Done keep everything '
            'sorted.',
        image: 'tasks_today',
        spots: [GuideSpot(0.558, 0.778, 0.395, 0.081, pill: true)],
      ),
      GuideStep(
        title: 'Write what needs doing',
        body:
            'Try typing "birthday tomorrow" or "urgent meeting" — LifeFlow '
            'suggests the type, date and priority for you.',
        image: 'tasks_add',
        spots: [GuideSpot(0.095, 0.378, 0.81, 0.076)],
      ),
      GuideStep(
        title: 'Pick a date and a reminder',
        body:
            'Choose a day and time, then when to be reminded. Alert style '
            'sets how strongly the reminder gets your attention.',
        image: 'tasks_when',
        spots: [
          GuideSpot(0.092, 0.214, 0.2, 0.046, pill: true),
          GuideSpot(0.092, 0.77, 0.337, 0.046, pill: true),
        ],
      ),
      GuideStep(
        title: 'Repeat it',
        body:
            'Turn on Recurring for things you do every day, week, month or '
            'year — pick the days it repeats on.',
        image: 'tasks_repeat',
        spots: [GuideSpot(0.753, 0.313, 0.143, 0.045, pill: true)],
      ),
      GuideStep(
        title: 'Break it into steps',
        body: 'Add sub-tasks and tick them off one by one.',
        image: 'tasks_subtasks',
        spots: [GuideSpot(0.092, 0.721, 0.805, 0.077)],
      ),
      GuideStep(
        title: 'Done? Tap the circle',
        body:
            'It is ticked off and moves to Done. A repeating task moves on '
            'to its next date.',
        image: 'tasks_today',
        spots: [GuideSpot(0.09, 0.392, 0.072, 0.036, pill: true)],
      ),
    ],
  ),
  VisualGuide(
    title: 'Track services',
    subtitle: 'Car, AC, home upkeep',
    icon: Icons.build_rounded,
    color: _sky,
    steps: [
      GuideStep(
        title: 'Add your car or home first',
        body:
            'In Services, tap the house button at the top to add an asset '
            '— your car, home, office or anything else.',
        image: 'services_home',
        spots: [_servicesAddAsset],
      ),
      GuideStep(
        title: 'Name it and pick a type',
        body: 'Give it a name you recognise and choose what kind it is.',
        image: 'services_asset',
        spots: [
          GuideSpot(0.095, 0.386, 0.81, 0.076),
          GuideSpot(0.09, 0.589, 0.82, 0.221),
        ],
      ),
      GuideStep(
        title: 'Then tap "Add Service"',
        body:
            'A service is anything that needs doing again: oil change, '
            'AC cleaning, pest control…',
        image: 'services_home',
        spots: [_servicesFab],
      ),
      GuideStep(
        title: 'Pick the asset and the service',
        body: 'Choose which asset, then type the service or tap a suggestion.',
        image: 'services_add',
        spots: [
          GuideSpot(0.09, 0.422, 0.79, 0.048, pill: true),
          GuideSpot(0.095, 0.581, 0.81, 0.077),
        ],
      ),
      GuideStep(
        title: 'When, and how often?',
        body:
            'Enter when it was last done and how often it is needed. '
            'LifeFlow works out the next date and reminds you.',
        image: 'services_schedule',
        spots: [
          GuideSpot(0.095, 0.255, 0.81, 0.075),
          GuideSpot(0.633, 0.491, 0.254, 0.046, pill: true),
        ],
      ),
      GuideStep(
        title: 'Serviced? Tap "Mark done"',
        body:
            'Anything due soon or overdue shows under Needs attention. Mark '
            'it done and the next date is set.',
        image: 'services_home',
        spots: [_servicesMarkDone],
      ),
    ],
  ),
  VisualGuide(
    title: 'Quick Add from home',
    subtitle: 'Add without opening',
    icon: Icons.widgets_rounded,
    color: _blue,
    androidOnly: true,
    steps: [
      GuideStep(
        title: 'Add the Quick Add widget',
        body:
            'Long-press your home screen (or the LifeFlow icon) → Widgets → '
            'LifeFlow, then drag Quick Add onto the screen.',
        image: 'quick_widget_pick',
        spots: [GuideSpot(0.307, 0.779, 0.387, 0.061, pill: true)],
      ),
      GuideStep(
        title: 'Tap + any time',
        body: 'Add something straight from your home screen.',
        image: 'quick_widget_home',
        spots: [GuideSpot(0.568, 0.307, 0.085, 0.044, pill: true)],
      ),
      GuideStep(
        title: 'Amount, category — Save',
        body: 'Type the amount, tap a category and an account, then Save.',
        image: 'quick_expense',
        spots: [
          GuideSpot(0.092, 0.326, 0.817, 0.088),
          GuideSpot(0.512, 0.75, 0.4, 0.065, pill: true),
        ],
      ),
      GuideStep(
        title: 'Tasks too',
        body: 'Switch to Task to note a to-do with a date.',
        image: 'quick_task',
        spots: [GuideSpot(0.633, 0.237, 0.267, 0.06)],
      ),
      GuideStep(
        title: 'In the app: Quick Add',
        body:
            'On the Dashboard, the Quick Add button opens this menu — add '
            'income, an expense, a bill, task, asset or service.',
        image: 'quick_in_app',
        spots: [GuideSpot(0.375, 0.61, 0.25, 0.15)],
      ),
    ],
  ),
  VisualGuide(
    title: 'Your dashboard',
    subtitle: 'Everything at a glance',
    icon: Icons.dashboard_rounded,
    color: _indigo,
    steps: [
      GuideStep(
        title: 'Your month at a glance',
        body:
            'Tap the arrows to see another month — balance, income and '
            'expense change with it.',
        image: 'dash_top',
        spots: [GuideSpot(0.05, 0.355, 0.9, 0.084)],
      ),
      GuideStep(
        title: 'Net worth and accounts',
        body:
            'What you own minus what you owe, across all accounts. Tap it '
            'to open your accounts.',
        image: 'dash_networth',
        spots: [GuideSpot(0.617, 0.1, 0.283, 0.032, pill: true)],
      ),
      GuideStep(
        title: 'What is coming up',
        body:
            'Upcoming bills, today\'s tasks and service reminders. Tap See '
            'all for the full list.',
        image: 'dash_lists',
        spots: [GuideSpot(0.725, 0.163, 0.188, 0.038, pill: true)],
      ),
      GuideStep(
        title: 'Need help?',
        body: 'Tap Help any time for these guides and answers.',
        image: 'dash_top',
        spots: [GuideSpot(0.742, 0.124, 0.18, 0.04, pill: true)],
      ),
    ],
  ),
  VisualGuide(
    title: 'Back up and restore',
    subtitle: 'Keep your data safe',
    icon: Icons.backup_rounded,
    color: _red,
    steps: [
      GuideStep(
        title: 'Settings → Create Backup',
        body:
            'In Settings, open Backup & Data and tap Create Backup. Save the '
            'file somewhere safe — Google Drive, email or your computer.',
        image: 'backup_settings',
        spots: [GuideSpot(0.095, 0.167, 0.81, 0.115)],
      ),
      GuideStep(
        title: 'New phone? Restore Backup',
        body: 'Tap Restore Backup and pick your backup file.',
        image: 'backup_settings',
        spots: [GuideSpot(0.095, 0.65, 0.81, 0.115)],
      ),
      GuideStep(
        title: 'Merge or Replace all',
        body:
            'Merge adds only what is missing. Replace all makes the app '
            'exactly like the backup — if anything goes wrong, your current '
            'data is put back.',
        image: 'backup_restore',
        spots: [
          GuideSpot(0.13, 0.678, 0.742, 0.071),
          GuideSpot(0.13, 0.764, 0.742, 0.07),
        ],
      ),
    ],
  ),
];

// ── Strip on the Help screen ────────────────────────────────────────────────

/// "Visual guides" heading + a horizontal row of guide cards.
class VisualGuidesStrip extends StatelessWidget {
  const VisualGuidesStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final guides = platformVisualGuides;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Row(
            children: [
              Icon(
                Icons.play_lesson_rounded,
                size: 20,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Visual guides',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                'Step by step',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          // Grows with the phone's text size so the titles always fit.
          height: 96 + 56 * MediaQuery.textScalerOf(context).scale(1),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: guides.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) => _GuideCard(guide: guides[i]),
          ),
        ),
      ],
    );
  }
}

class _GuideCard extends StatelessWidget {
  final VisualGuide guide;

  const _GuideCard({required this.guide});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Material(
      color: dark
          ? guide.color.withValues(alpha: 0.16)
          : Color.alphaBlend(guide.color.withValues(alpha: 0.08), Colors.white),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => GuideScreen(guide: guide)),
          );
        },
        child: Container(
          width: 140,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: guide.color.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      guide.color,
                      Color.lerp(guide.color, Colors.black, 0.25)!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(guide.icon, color: Colors.white, size: 22),
              ),
              const Spacer(),
              Text(
                guide.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.play_circle_fill_rounded,
                    size: 14,
                    color: guide.color,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${guide.steps.length} steps',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: guide.color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Guide player ────────────────────────────────────────────────────────────

/// One guide: swipe (or Next / Back) through its steps.
class GuideScreen extends StatefulWidget {
  final VisualGuide guide;

  const GuideScreen({super.key, required this.guide});

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  final _pages = PageController();
  int _index = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _precache(1);
  }

  /// Loads the next screenshot ahead of time so swiping never shows a gap.
  void _precache(int i) {
    final steps = widget.guide.steps;
    if (i < 0 || i >= steps.length) return;
    precacheImage(AssetImage(steps[i].asset), context).ignore();
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int i) {
    HapticFeedback.selectionClick();
    _pages.animateToPage(
      i,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final guide = widget.guide;
    final theme = Theme.of(context);
    final steps = guide.steps;
    final last = _index == steps.length - 1;

    return Scaffold(
      appBar: AppBar(
        title: Text(guide.title),
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: steps.length,
                onPageChanged: (i) {
                  setState(() => _index = i);
                  _precache(i + 1);
                },
                itemBuilder: (context, i) => _StepPage(
                  step: steps[i],
                  number: i + 1,
                  total: steps.length,
                  color: guide.color,
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < steps.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _index ? 20 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == _index
                          ? guide.color
                          : theme.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Row(
                children: [
                  if (_index > 0) ...[
                    Expanded(
                      child: LifeButton(
                        label: 'Back',
                        kind: LifeButtonKind.tonal,
                        onPressed: () => _go(_index - 1),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    flex: 2,
                    child: LifeButton(
                      label: last ? 'Got it' : 'Next',
                      icon: last ? Icons.check_rounded : null,
                      onPressed: last
                          ? () => Navigator.pop(context)
                          : () => _go(_index + 1),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepPage extends StatelessWidget {
  final GuideStep step;
  final int number;
  final int total;
  final Color color;

  const _StepPage({
    required this.step,
    required this.number,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Column(
          children: [
            // The screenshot, as tall as the room allows.
            SizedBox(
              height: (constraints.maxHeight * 0.66).clamp(260.0, 560.0),
              child: Center(
                child: _Screenshot(step: step, color: color),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                'Step $number of $total',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              step.title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              step.body,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Screenshot with rings ───────────────────────────────────────────────────

/// A real screenshot in a slim phone frame, with a pulsing ring on each
/// spot to tap.
class _Screenshot extends StatelessWidget {
  final GuideStep step;
  final Color color;

  const _Screenshot({required this.step, required this.color});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    const frame = 5.0;
    return Semantics(
      image: true,
      label: step.title,
      child: AspectRatio(
        aspectRatio: guideImageAspect,
        child: Container(
          padding: const EdgeInsets.all(frame),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF475569) : const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.4 : 0.16),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(21),
            child: LayoutBuilder(
              builder: (context, box) {
                final w = box.maxWidth;
                final h = box.maxHeight;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      step.asset,
                      fit: BoxFit.fill,
                      gaplessPlayback: true,
                      // Decode at the size shown, not the full file.
                      cacheWidth: (w * MediaQuery.devicePixelRatioOf(context))
                          .round()
                          .clamp(1, 600),
                      errorBuilder: (_, _, _) =>
                          const ColoredBox(color: Color(0xFFE2E8F0)),
                    ),
                    for (final s in step.spots)
                      Positioned(
                        left: s.left * w,
                        top: s.top * h,
                        width: s.width * w,
                        height: s.height * h,
                        child: _Ring(
                          radius: s.pill
                              ? s.height * h / 2
                              : (0.03 * w).clamp(4.0, s.height * h / 2),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Pulsing ring around a spot + a small hand: "tap here".
class _Ring extends StatefulWidget {
  final double radius;

  const _Ring({required this.radius});

  @override
  State<_Ring> createState() => _RingState();
}

class _RingState extends State<_Ring> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    const ring = Color(0xFFF59E0B);
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Steady outline on the spot itself.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.radius),
                border: Border.all(color: ring, width: 2.5),
                color: ring.withValues(alpha: 0.08),
              ),
            ),
          ),
          // Ripple that grows out of it and fades.
          Positioned(
            left: -8,
            top: -8,
            right: -8,
            bottom: -8,
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = still ? 0.4 : _c.value;
                return Container(
                  margin: EdgeInsets.all(8 * (1 - t)),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.radius + 8 * t),
                    border: Border.all(
                      color: ring.withValues(alpha: (1 - t) * 0.8),
                      width: 2,
                    ),
                  ),
                );
              },
            ),
          ),
          const Positioned(
            right: -6,
            bottom: -14,
            child: Icon(
              Icons.touch_app_rounded,
              size: 24,
              color: ring,
              shadows: [Shadow(color: Color(0x66000000), blurRadius: 4)],
            ),
          ),
        ],
      ),
    );
  }
}
