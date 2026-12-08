import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/widgets/build_tracker.dart';
import 'package:trading_app/core/widgets/change_text.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';

enum _Flash { none, up, down }

/// One quote row. The flash follows the last tick, not the session change.
class QuoteFlashRow extends StatefulWidget {
  const QuoteFlashRow({
    required this.quote,
    this.onTap,
    this.trailing,
    super.key,
  });

  final Quote quote;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  State<QuoteFlashRow> createState() => _QuoteFlashRowState();
}

class _QuoteFlashRowState extends State<QuoteFlashRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  _Flash _flash = _Flash.none;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    )..addStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() => _flash = _Flash.none);
    }
  }

  @override
  void didUpdateWidget(QuoteFlashRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.quote;
    if (next.sequence == oldWidget.quote.sequence) {
      return;
    }
    if (next.ltpPaise == next.previousLtpPaise) {
      return;
    }
    setState(() {
      _flash = next.ltpPaise > next.previousLtpPaise ? _Flash.up : _Flash.down;
    });
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller
      ..removeStatusListener(_onStatus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    BuildTracker.report(context, widget.quote.symbol);
    final colors = Theme.of(context).extension<TradeColors>()!;
    final quote = widget.quote;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final flashColor = switch (_flash) {
          _Flash.up => colors.gainFlash,
          _Flash.down => colors.lossFlash,
          _Flash.none => Colors.transparent,
        };
        final opacity = _flash == _Flash.none ? 0.0 : 1 - _controller.value;
        return Material(
          key: Key('flash-${quote.symbol}-${_flash.name}'),
          color: flashColor.withValues(alpha: flashColor.a * opacity),
          child: child,
        );
      },
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: widget.onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(
                        quote.symbol,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: NumericText(
                        formatInrPaise(quote.ltpPaise),
                        key: Key('ltp-${quote.symbol}'),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: SignedMoneyText(
                        quote.sessionChangePaise,
                        key: Key('change-${quote.symbol}'),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: SignedPercentText(
                        quote.sessionChangeHundredths,
                        key: Key('change-pct-${quote.symbol}'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (widget.trailing != null) widget.trailing!,
        ],
      ),
    );
  }
}
