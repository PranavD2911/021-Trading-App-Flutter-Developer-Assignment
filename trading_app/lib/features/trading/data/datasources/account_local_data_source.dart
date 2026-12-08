import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/holding.dart';
import 'package:trading_app/features/trading/domain/entities/order_record.dart';

class DuplicateOrderException implements Exception {
  const DuplicateOrderException(this.orderId);

  final String orderId;
}

abstract interface class AccountLocalDataSource {
  Future<AccountSnapshot> load();

  Future<void> commitTrade({
    required int cashPaise,
    required Holding? upsert,
    required String? deleteSymbol,
    required OrderRecord order,
  });

  Future<OrderRecord?> findOrder(String id);
}
