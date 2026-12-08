import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/widgets/error_state.dart';
import 'package:trading_app/core/widgets/simulated_banner.dart';
import 'package:trading_app/features/trading/domain/entities/order_receipt.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';

class ConfirmationPage extends StatelessWidget {
  const ConfirmationPage({required this.receipt, super.key});

  final OrderReceipt? receipt;

  @override
  Widget build(BuildContext context) {
    final filled = receipt;
    return Scaffold(
      appBar: AppBar(title: const Text('Order filled')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SimulatedTradingBanner(),
          Expanded(
            child: filled == null
                ? ErrorState(
                    message: 'This confirmation has no receipt.',
                    onRetry: () => context.go('/orders'),
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(
                        '${filled.side.label} filled',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'This receipt does not change when prices move.',
                      ),
                      const SizedBox(height: 16),
                      _Row(
                        'Symbol',
                        filled.symbol,
                        const Key('confirm-symbol'),
                      ),
                      _Row(
                        'Side',
                        filled.side.label,
                        const Key('confirm-side'),
                      ),
                      _Row(
                        'Quantity',
                        '${filled.quantity}',
                        const Key('confirm-qty'),
                      ),
                      _Row(
                        'Fill price',
                        formatInrPaise(filled.fillPricePaise),
                        const Key('confirm-price'),
                      ),
                      _Row(
                        'Total',
                        formatInrPaise(filled.totalPaise),
                        const Key('confirm-total'),
                      ),
                      _Row(
                        'Cash left',
                        formatInrPaise(filled.remainingCashPaise),
                        const Key('confirm-cash'),
                      ),
                      _Row(
                        'Time',
                        formatTimestamp(filled.executedAt),
                        const Key('confirm-time'),
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        key: const Key('back-to-market'),
                        onPressed: () => context.go('/market'),
                        child: const Text('View market'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        key: const Key('back-to-holdings'),
                        onPressed: () => context.go('/holdings'),
                        child: const Text('View holdings'),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, this.valueKey);

  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Flexible(
            child: Text(value, key: valueKey, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}
