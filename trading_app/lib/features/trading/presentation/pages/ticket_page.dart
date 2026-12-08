import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/widgets/simulated_banner.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';
import 'package:trading_app/features/trading/presentation/bloc/ticket_bloc.dart';

class TicketPage extends StatelessWidget {
  const TicketPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<TicketBloc, TicketState>(
      listenWhen: (previous, current) =>
          previous.receipt != current.receipt && current.receipt != null,
      listener: (context, state) {
        final receipt = state.receipt;
        if (receipt == null) {
          return;
        }
        context.pushReplacement('/confirmation', extra: receipt);
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          title: BlocSelector<TicketBloc, TicketState, String>(
            selector: (state) => state.symbol,
            builder: (context, symbol) => Text(symbol),
          ),
        ),
        body: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SimulatedTradingBanner(),
            Expanded(child: _TicketForm()),
          ],
        ),
      ),
    );
  }
}

class _TicketForm extends StatefulWidget {
  const _TicketForm();

  @override
  State<_TicketForm> createState() => _TicketFormState();
}

class _TicketFormState extends State<_TicketForm> {
  late final TextEditingController _quantity = TextEditingController();

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TicketBloc, TicketState>(
      listenWhen: (previous, current) =>
          previous.quantityText != current.quantityText &&
          current.quantityText != _quantity.text,
      listener: (context, state) {
        _quantity.value = TextEditingValue(
          text: state.quantityText,
          selection: TextSelection.collapsed(offset: state.quantityText.length),
        );
      },
      buildWhen: (previous, current) =>
          previous.side != current.side ||
          previous.quote != current.quote ||
          previous.cashPaise != current.cashPaise ||
          previous.heldQuantity != current.heldQuantity ||
          previous.phase != current.phase ||
          previous.message != current.message ||
          previous.quantityText != current.quantityText,
      builder: (context, state) {
        final message = state.message ?? state.validationMessage;
        final projected = state.projectedPaise;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<OrderSide>(
              segments: const [
                ButtonSegment(value: OrderSide.buy, label: Text('Buy')),
                ButtonSegment(value: OrderSide.sell, label: Text('Sell')),
              ],
              selected: {state.side},
              onSelectionChanged: state.phase == TicketPhase.editing
                  ? (selection) => context.read<TicketBloc>().add(
                      TicketSideChanged(selection.first),
                    )
                  : null,
            ),
            const SizedBox(height: 16),
            _InfoRow(
              label: 'LTP',
              value: state.quote == null
                  ? '—'
                  : formatInrPaise(state.quote!.ltpPaise),
              valueKey: const Key('ticket-ltp'),
            ),
            _InfoRow(
              label: 'Available cash',
              value: formatInrPaise(state.cashPaise),
              valueKey: const Key('available-cash'),
            ),
            _InfoRow(
              label: 'Shares held',
              value: '${state.heldQuantity}',
              valueKey: const Key('held-quantity'),
            ),
            _InfoRow(
              label: 'Projected value',
              value: projected == null ? '—' : formatInrPaise(projected),
              valueKey: const Key('projected-value'),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('quantity-field'),
              controller: _quantity,
              enabled: state.phase == TicketPhase.editing,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Quantity',
                helperText: 'Whole shares only',
              ),
              onChanged: (value) =>
                  context.read<TicketBloc>().add(TicketQuantityChanged(value)),
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message,
                key: const Key('ticket-error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'The order fills at the latest price when it is accepted. That price can differ from this preview.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('submit-order'),
              onPressed: state.canSubmit
                  ? () =>
                        context.read<TicketBloc>().add(const TicketSubmitted())
                  : null,
              child: state.phase == TicketPhase.submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text('${state.side.label} ${state.symbol}'),
            ),
          ],
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Flexible(
            child: Text(
              value,
              key: valueKey,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class UnknownSymbolPage extends StatelessWidget {
  const UnknownSymbolPage({required this.symbol, super.key});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ticket')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Unknown stock "$symbol".'),
        ),
      ),
    );
  }
}
