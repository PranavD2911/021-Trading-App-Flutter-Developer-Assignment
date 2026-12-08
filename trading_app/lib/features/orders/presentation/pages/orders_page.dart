import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/widgets/empty_state.dart';
import 'package:trading_app/core/widgets/simulated_banner.dart';
import 'package:trading_app/features/orders/presentation/bloc/orders_bloc.dart';
import 'package:trading_app/features/trading/domain/entities/order_record.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SimulatedTradingBanner(),
          Expanded(
            child: BlocSelector<OrdersBloc, OrdersState, List<OrderRecord>>(
              selector: (state) => state.orders,
              builder: (context, orders) {
                if (orders.isEmpty) {
                  return const EmptyState(
                    key: Key('orders-empty'),
                    icon: Icons.receipt_long_outlined,
                    title: 'No orders',
                    message:
                        'Filled orders appear here. Rejected orders do not.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 12),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return Card(
                      key: Key('order-${order.id}'),
                      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                      child: ListTile(
                        title: Text('${order.side.label} ${order.symbol}'),
                        subtitle: Text(
                          '${order.quantity} @ ${formatInrPaise(order.fillPricePaise)}\n'
                          '${formatTimestamp(order.executedAt)} · Cash ${formatInrPaise(order.resultingCashPaise)}',
                        ),
                        isThreeLine: true,
                        trailing: Text(formatInrPaise(order.totalPaise)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
