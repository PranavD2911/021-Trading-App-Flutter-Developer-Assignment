import 'package:trading_app/core/errors/result.dart';
import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/order_receipt.dart';
import 'package:trading_app/features/trading/domain/entities/place_order_request.dart';

abstract interface class AccountRepository {
  AccountSnapshot get current;
  Stream<AccountSnapshot> watch();
  Future<Result<OrderReceipt>> placeOrder(PlaceOrderRequest request);
  Future<void> dispose();
}
