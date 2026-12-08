import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/money/money.dart';

class NumericText extends StatelessWidget {
  const NumericText(
    this.text, {
    this.style,
    this.textAlign = TextAlign.right,
    super.key,
  });

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.bodyMedium;
    return Text(
      text,
      textAlign: textAlign,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: (style ?? base)?.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

class SignedMoneyText extends StatelessWidget {
  const SignedMoneyText(this.paise, {this.style, super.key});

  final int paise;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<TradeColors>()!;
    final color = paise > 0
        ? colors.gain
        : paise < 0
        ? colors.loss
        : Theme.of(context).colorScheme.onSurface;
    return NumericText(
      formatInrPaise(paise, signed: true),
      textAlign: TextAlign.right,
      style: (style ?? const TextStyle()).copyWith(color: color),
    );
  }
}

class SignedPercentText extends StatelessWidget {
  const SignedPercentText(this.hundredths, {super.key});

  final int? hundredths;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<TradeColors>()!;
    final color = hundredths == null
        ? Theme.of(context).colorScheme.onSurfaceVariant
        : hundredths! > 0
        ? colors.gain
        : hundredths! < 0
        ? colors.loss
        : Theme.of(context).colorScheme.onSurface;
    return NumericText(
      formatSignedPercent(hundredths),
      style: TextStyle(color: color),
    );
  }
}
