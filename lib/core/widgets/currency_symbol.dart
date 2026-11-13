import 'package:flutter/material.dart';

import 'motion.dart';
import '../../data/models/currency_model.dart';

/// The currency's glyph — the tinted PNG mark when the currency ships one
/// (AED today), otherwise its plain text symbol.
///
/// Use this anywhere a currency amount is rendered so the mark stays
/// consistent across the app instead of some screens showing `AED`, some the
/// Arabic `د.إ`, and the dashboard the PNG.
class CurrencySymbol extends StatelessWidget {
  const CurrencySymbol(
    this.code, {
    super.key,
    this.size,
    this.color,
    this.fontWeight,
  });

  final String code;

  /// Box for the PNG mark / font size for the text fallback. Defaults to the
  /// ambient [DefaultTextStyle] font size (or 14).
  final double? size;
  final Color? color;
  final FontWeight? fontWeight;

  @override
  Widget build(BuildContext context) {
    final currency = Currencies.fromCode(code);
    final baseStyle = DefaultTextStyle.of(context).style;
    final resolvedColor = color ?? baseStyle.color;
    final resolvedSize = size ?? baseStyle.fontSize ?? 14;

    if (currency.pngAsset != null) {
      return Image.asset(
        currency.pngAsset!,
        width: resolvedSize,
        height: resolvedSize,
        color: resolvedColor,
        colorBlendMode: BlendMode.srcIn,
      );
    }
    return Text(
      currency.symbol,
      style: TextStyle(
        fontSize: resolvedSize,
        color: resolvedColor,
        fontWeight: fontWeight,
      ),
    );
  }
}

/// [CurrencySymbol] + gap + formatted amount on one line, sharing a single
/// text [style]. Prepends a minus sign for negative amounts when [signed] is
/// true (the amount is always rendered as its absolute value).
class MoneyText extends StatelessWidget {
  const MoneyText(
    this.code,
    this.amount, {
    super.key,
    this.style,
    this.color,
    this.glyphSize,
    this.signed = false,
    this.decimals,
    this.gap = 3,
    this.animate = false,
  });

  final String code;
  final double amount;
  final TextStyle? style;
  final Color? color;
  final double? glyphSize;
  final bool signed;

  /// Fixed decimal places. When null, uses the currency's own precision.
  final int? decimals;
  final double gap;

  /// Count up / roll to the amount (see [CountUp]) instead of showing it
  /// straight away.
  final bool animate;

  @override
  Widget build(BuildContext context) {
    if (!animate) return _build(context, amount);
    return CountUp(value: amount, builder: _build);
  }

  Widget _build(BuildContext context, double amount) {
    final currency = Currencies.fromCode(code);
    final effective = (style ?? DefaultTextStyle.of(context).style).copyWith(
      color: color ?? style?.color,
    );
    final negative = signed && amount < 0;
    final text = decimals != null
        ? amount.abs().toStringAsFixed(decimals!)
        : currency.format(amount.abs(), showSymbol: false);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (negative) Text('−', style: effective),
        CurrencySymbol(
          code,
          size: glyphSize ?? ((effective.fontSize ?? 14) + 1),
          color: effective.color,
          fontWeight: effective.fontWeight,
        ),
        SizedBox(width: gap),
        Text(text, style: effective),
      ],
    );
  }
}
