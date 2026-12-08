import 'package:trading_app/core/constants/stock_universe.dart';
import 'package:trading_app/core/constants/trading_constants.dart';
import 'package:trading_app/core/errors/app_failure.dart';
import 'package:trading_app/core/errors/result.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/holding.dart';
import 'package:trading_app/features/trading/domain/entities/order_receipt.dart';
import 'package:trading_app/features/trading/domain/entities/order_record.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';
import 'package:trading_app/features/trading/domain/entities/place_order_request.dart';

class TradeOutcome {
  const TradeOutcome({required this.snapshot, required this.receipt});

  final AccountSnapshot snapshot;
  final OrderReceipt receipt;
}

/// Pure fill. The caller must pass the price captured inside the write lock.
Result<TradeOutcome> executeTrade({
  required AccountSnapshot account,
  required PlaceOrderRequest request,
  required int fillPricePaise,
  required DateTime executedAt,
}) {
  if (!StockUniverse.contains(request.symbol)) {
    return const Err(ValidationFailure('Unknown stock'));
  }
  if (request.quantity <= 0 || request.quantity > maxShareQuantity) {
    return const Err(ValidationFailure('Enter a whole number of shares'));
  }
  if (fillPricePaise <= 0) {
    return const Err(MissingQuoteFailure('Live price is unavailable'));
  }
  final amount = multiplyMoney(request.quantity, fillPricePaise);
  if (amount == null) {
    return const Err(ValidationFailure('Order value is too large'));
  }

  final existing = account.holdingFor(request.symbol);
  final holdings = Map<String, Holding>.from(account.holdings);
  late final int cashPaise;

  switch (request.side) {
    case OrderSide.buy:
      if (amount > account.cashPaise) {
        return const Err(
          InsufficientCashFailure('Not enough cash for this order'),
        );
      }
      cashPaise = account.cashPaise - amount;
      final priorQuantity = existing?.quantity ?? 0;
      final priorCost = existing?.costBasisPaise ?? 0;
      holdings[request.symbol] = Holding(
        symbol: request.symbol,
        quantity: priorQuantity + request.quantity,
        costBasisPaise: priorCost + amount,
      );
    case OrderSide.sell:
      final held = existing?.quantity ?? 0;
      if (existing == null || request.quantity > held) {
        return const Err(
          InsufficientQuantityFailure('Not enough shares to sell'),
        );
      }
      final nextCash = account.cashPaise + amount;
      if (nextCash < account.cashPaise) {
        return const Err(ValidationFailure('Cash balance would overflow'));
      }
      cashPaise = nextCash;
      if (request.quantity == held) {
        holdings.remove(request.symbol);
      } else {
        final allocated = allocateCost(
          oldCost: existing.costBasisPaise,
          soldQty: request.quantity,
          oldQty: held,
        );
        holdings[request.symbol] = Holding(
          symbol: request.symbol,
          quantity: held - request.quantity,
          costBasisPaise: existing.costBasisPaise - allocated,
        );
      }
  }

  final seq = account.orders.isEmpty ? 1 : account.orders.first.seq + 1;
  final order = OrderRecord(
    id: request.requestId,
    symbol: request.symbol,
    side: request.side,
    quantity: request.quantity,
    fillPricePaise: fillPricePaise,
    totalPaise: amount,
    executedAt: executedAt,
    resultingCashPaise: cashPaise,
    seq: seq,
  );
  final snapshot = AccountSnapshot(
    cashPaise: cashPaise,
    holdings: Map.unmodifiable(holdings),
    orders: List.unmodifiable([order, ...account.orders]),
    revision: account.revision + 1,
  );
  return Success(
    TradeOutcome(snapshot: snapshot, receipt: OrderReceipt.fromOrder(order)),
  );
}
