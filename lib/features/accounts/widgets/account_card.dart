import 'package:flutter/material.dart';

import '../../../app/theme/lifeflow_theme.dart';
import '../../../core/widgets/currency_symbol.dart';
import '../../../core/widgets/icon_picker.dart';
import '../../../data/models/account.dart';

/// Width ÷ height of a real bank card (ISO/IEC 7810 ID-1).
const double kBankCardAspectRatio = 1.586;

/// Label for an account type, e.g. "Credit Card".
String accountTypeLabel(AccountType type) {
  switch (type) {
    case AccountType.bankAccount:
      return 'Bank Account';
    case AccountType.savings:
      return 'Savings';
    case AccountType.creditCard:
      return 'Credit Card';
    case AccountType.cash:
      return 'Cash';
    case AccountType.wallet:
      return 'Wallet';
  }
}

/// "•••• 4821" style masked number, or null when there are no digits to
/// show. Only the given last digits are ever displayed.
String? maskedAccountNumber(String? lastDigits) {
  final digits = lastDigits?.replaceAll(RegExp(r'\D'), '') ?? '';
  if (digits.isEmpty) return null;
  return '••••  ••••  ••••  $digits';
}

/// The shared card surface: rounded gradient with soft light circles and a
/// sheen, used by both the account cards and the net worth card so they
/// read as one family.
class BankCardSurface extends StatelessWidget {
  final List<Color> colors;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const BankCardSurface({
    super.key,
    required this.colors,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 18),
  });

  static const double radius = 22;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: isDark ? 0.45 : 0.30),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
          ),
          child: Stack(
            children: [
              // Decorative light circles, top-right and bottom-left.
              Positioned(
                right: -60,
                top: -70,
                child: _Circle(size: 210, alpha: 0.10),
              ),
              Positioned(
                right: 40,
                top: -110,
                child: _Circle(size: 170, alpha: 0.06),
              ),
              Positioned(
                left: -50,
                bottom: -90,
                child: _Circle(size: 180, alpha: 0.07),
              ),
              // Soft diagonal sheen.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.12),
                        Colors.white.withValues(alpha: 0.0),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                      stops: const [0, 0.45, 1],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                    borderRadius: BorderRadius.circular(radius),
                  ),
                ),
              ),
              Padding(padding: padding, child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  final double size;
  final double alpha;

  const _Circle({required this.size, required this.alpha});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    );
  }
}

/// Gradient colours for an account's card, from its chosen colour.
List<Color> accountCardColors(int colorValue) {
  final base = Color(colorValue);
  return [
    Color.lerp(base, Colors.black, 0.38)!,
    Color.lerp(base, Colors.white, 0.06)!,
  ];
}

/// An account drawn as a credit / debit card: type, chip, masked number,
/// name and balance (and the limit used, for credit cards).
class AccountCardFace extends StatelessWidget {
  final String name;
  final AccountType type;
  final String iconKey;
  final int color;
  final String currency;
  final String? lastDigits;

  /// Current balance (amount owed, for credit cards). Null hides it — used
  /// by the add/edit preview before the account exists.
  final double? balance;
  final double? creditLimit;

  const AccountCardFace({
    super.key,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.color,
    required this.currency,
    this.lastDigits,
    this.balance,
    this.creditLimit,
  });

  factory AccountCardFace.fromAccount(
    Account account, {
    Key? key,
    double? balance,
  }) {
    return AccountCardFace(
      key: key,
      name: account.name,
      type: account.type,
      iconKey: account.iconKey,
      color: account.color,
      currency: account.currency,
      lastDigits: account.lastDigits,
      balance: balance,
      creditLimit: account.creditLimit,
    );
  }

  bool get _isCredit => type == AccountType.creditCard;
  bool get _hasChip => type != AccountType.cash;

  static const double _designWidth = 340;

  @override
  Widget build(BuildContext context) {
    const white70 = Color(0xB3FFFFFF);
    final masked = maskedAccountNumber(lastDigits);
    final limit = creditLimit;
    final usedShare = _isCredit && limit != null && limit > 0 && balance != null
        ? (balance! / limit).clamp(0.0, 1.0)
        : null;

    // Laid out at one design size and scaled as a whole, like a real card:
    // it looks the same on every screen width, and nothing inside can
    // overflow on small phones. Very large system text is capped a little
    // for the same reason.
    return AspectRatio(
      aspectRatio: kBankCardAspectRatio,
      child: FittedBox(
        child: SizedBox(
          width: _designWidth,
          height: _designWidth / kBankCardAspectRatio,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.15,
            child: BankCardSurface(
              colors: accountCardColors(color),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Top row: icon + type, contactless mark ──
                  Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(
                          IconPicker.getIcon(iconKey),
                          size: 17,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          accountTypeLabel(type).toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ),
                      if (_hasChip)
                        const Icon(
                          Icons.contactless_outlined,
                          color: white70,
                          size: 22,
                        ),
                    ],
                  ),
                  const Spacer(),
                  // ── Chip + masked number ──
                  if (_hasChip) const _CardChip(),
                  if (masked != null) ...[
                    const SizedBox(height: 10),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        masked,
                        maxLines: 1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.6,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  // ── Bottom row: name, balance ──
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          name.trim().isEmpty ? 'Account name' : name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: name.trim().isEmpty ? white70 : Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (balance != null) ...[
                        const SizedBox(width: 12),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                // An overpaid card is in credit.
                                !_isCredit
                                    ? 'Balance'
                                    : balance! < 0
                                    ? 'Credit'
                                    : 'Owed',
                                style: const TextStyle(
                                  color: white70,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: MoneyText(
                                  currency,
                                  _isCredit ? balance!.abs() : balance!,
                                  signed: !_isCredit,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (usedShare != null) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: usedShare,
                        minHeight: 4,
                        backgroundColor: Colors.white.withValues(alpha: 0.18),
                        valueColor: const AlwaysStoppedAnimation(Colors.white),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The small gold EMV chip.
class _CardChip extends StatelessWidget {
  const _CardChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 28,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF3D98B), Color(0xFFC9A44C)],
        ),
        border: Border.all(color: const Color(0x55000000), width: 0.6),
      ),
      child: CustomPaint(painter: _ChipLinesPainter()),
    );
  }
}

class _ChipLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x66000000)
      ..strokeWidth = 0.7
      ..style = PaintingStyle.stroke;
    final w = size.width, h = size.height;
    canvas.drawLine(Offset(0, h / 2), Offset(w, h / 2), p);
    canvas.drawLine(Offset(w * 0.34, 0), Offset(w * 0.34, h), p);
    canvas.drawLine(Offset(w * 0.66, 0), Offset(w * 0.66, h), p);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w / 2, h / 2),
          width: w * 0.32,
          height: h * 0.5,
        ),
        const Radius.circular(3),
      ),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Net worth shown in the same card style, on the brand gradient.
class NetWorthCardFace extends StatelessWidget {
  /// Net worth, assets and debt per currency. One entry = single currency.
  final Map<String, double> netWorth;
  final Map<String, double> assets;
  final Map<String, double> debt;
  final int accountCount;

  /// Shows a small arrow (top-right) when the card opens another screen.
  final bool showOpenArrow;

  const NetWorthCardFace({
    super.key,
    required this.netWorth,
    required this.assets,
    required this.debt,
    required this.accountCount,
    this.showOpenArrow = false,
  });

  @override
  Widget build(BuildContext context) {
    const white70 = Color(0xB3FFFFFF);
    const debtColor = Color(0xFFFFCDD2);
    final multi = netWorth.length > 1;

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: BankCardSurface(
        colors: [
          LifeFlowPalette.brandStartOf(context),
          LifeFlowPalette.brandEndOf(context),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'NET WORTH',
                  style: TextStyle(
                    color: white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    multi
                        ? 'Multi-currency'
                        : '$accountCount account${accountCount == 1 ? '' : 's'}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (showOpenArrow) ...[
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            if (!multi)
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: MoneyText(
                  netWorth.keys.first,
                  netWorth.values.first,
                  signed: true,
                  animate: true,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              )
            else
              for (final e in netWorth.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: MoneyText(
                            e.key,
                            e.value,
                            signed: true,
                            animate: true,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _MiniAmount(
                            icon: Icons.arrow_upward_rounded,
                            currency: e.key,
                            value: assets[e.key] ?? 0,
                            color: white70,
                          ),
                          if ((debt[e.key] ?? 0) > 0)
                            _MiniAmount(
                              icon: Icons.arrow_downward_rounded,
                              currency: e.key,
                              value: debt[e.key] ?? 0,
                              color: debtColor,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
            if (!multi) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _Stat(
                      icon: Icons.trending_up_rounded,
                      label: 'Assets',
                      currency: netWorth.keys.first,
                      value: assets[netWorth.keys.first] ?? 0,
                      color: Colors.white,
                    ),
                  ),
                  Container(width: 1, height: 34, color: Colors.white24),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _Stat(
                      icon: Icons.credit_card_rounded,
                      label: 'Debt',
                      currency: netWorth.keys.first,
                      value: debt[netWorth.keys.first] ?? 0,
                      color: (debt[netWorth.keys.first] ?? 0) > 0
                          ? debtColor
                          : Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniAmount extends StatelessWidget {
  final IconData icon;
  final String currency;
  final double value;
  final Color color;

  const _MiniAmount({
    required this.icon,
    required this.currency,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: color),
        const SizedBox(width: 2),
        MoneyText(
          currency,
          value,
          decimals: 0,
          gap: 2,
          style: TextStyle(fontSize: 11, color: color),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String currency;
  final double value;
  final Color color;

  const _Stat({
    required this.icon,
    required this.label,
    required this.currency,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 13, color: Colors.white60),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white60, fontSize: 11),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: MoneyText(
            currency,
            value,
            animate: true,
            style: TextStyle(
              color: color,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
