import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/trading_constants.dart';
import 'package:trading_app/core/errors/app_failure.dart';
import 'package:trading_app/core/errors/result.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';
import 'package:trading_app/features/trading/domain/entities/place_order_request.dart';
import 'package:trading_app/features/trading/domain/services/quantity_parser.dart';
import 'package:trading_app/features/trading/domain/services/trade_calculator.dart';

void main() {
  test('formats paise without binary artifacts and groups INR', () {
    expect(formatInrPaise(initialCashPaise), '₹1,00,000.00');
    expect(formatInrPaise(52070), '₹520.70');
    expect(formatInrPaise(10414), '₹104.14');
    expect(formatInrPaise(60150), '₹601.50');
    expect(formatInrPaise(8080, signed: true), '+₹80.80');
    expect(formatInrPaise(-1), '-₹0.01');
    expect(formatInrPaise(0, signed: true), '₹0.00');
    expect(formatInrPaise(123456789), '₹12,34,567.89');
    expect(formatSignedPercent(1552), '+15.52%');
    expect(formatSignedPercent(-1250), '-12.50%');
    expect(formatSignedPercent(0), '0.00%');
    expect(formatSignedPercent(null), '—');
  });

  test('rounds display ratios half away from zero and rejects overflow', () {
    expect(percentHundredths(8080, 52070), 1552);
    expect(percentHundredths(-5000, 40000), -1250);
    expect(percentHundredths(1, 0), isNull);
    expect(averageCostPaise(40005, 4), 10001);
    expect(4 * averageCostPaise(40005, 4), isNot(40005));
    expect(multiplyMoney(1 << 40, 1 << 30), isNull);
    expect(
      allocateCost(oldCost: 10, soldQty: 1, oldQty: 3) +
          allocateCost(oldCost: 7, soldQty: 1, oldQty: 2) +
          3,
      10,
    );
  });

  test(
    'quantity parser rejects blank, zero, fractional, and oversized input',
    () {
      expect(
        (parseShareQuantity('  ') as Err<int>).failure,
        isA<ValidationFailure>(),
      );
      expect(
        (parseShareQuantity('0') as Err<int>).failure.message,
        contains('at least 1'),
      );
      expect(
        (parseShareQuantity('-2') as Err<int>).failure.message,
        contains('whole number'),
      );
      expect(
        (parseShareQuantity('1.5') as Err<int>).failure.message,
        contains('whole number'),
      );
      expect(
        (parseShareQuantity('1e2') as Err<int>).failure.message,
        contains('whole number'),
      );
      expect(
        (parseShareQuantity('100001') as Err<int>).failure.message,
        contains('100000'),
      );
      expect((parseShareQuantity('01') as Success<int>).value, 1);
      expect((parseShareQuantity('12') as Success<int>).value, 12);
    },
  );

  test('worked example: two buys, mark to market, partial sell', () {
    final clock = DateTime.utc(2026, 12, 8);
    var account = AccountSnapshot.initial;
    account = _buy(account, 'INFY', 3, 10010, 'a', clock);
    account = _buy(account, 'INFY', 2, 11020, 'b', clock);

    final holding = account.holdingFor('INFY')!;
    expect(holding.quantity, 5);
    expect(holding.costBasisPaise, 52070);
    expect(averageCostPaise(holding.costBasisPaise, holding.quantity), 10414);

    const ltp = 12030;
    final current = holding.quantity * ltp;
    final pnl = current - holding.costBasisPaise;
    expect(current, 60150);
    expect(pnl, 8080);
    expect(percentHundredths(pnl, holding.costBasisPaise), 1552);

    final sold = executeTrade(
      account: account,
      request: const PlaceOrderRequest(
        requestId: 'c',
        symbol: 'INFY',
        side: OrderSide.sell,
        quantity: 2,
      ),
      fillPricePaise: ltp,
      executedAt: clock,
    ) as Success<TradeOutcome>;
    expect(sold.value.receipt.totalPaise, 24060);
    expect(sold.value.snapshot.cashPaise, 9971990);
    expect(sold.value.snapshot.holdingFor('INFY')!.quantity, 3);
    expect(sold.value.snapshot.holdingFor('INFY')!.costBasisPaise, 31242);
    expect(formatInrPaise(sold.value.snapshot.cashPaise), '₹99,719.90');
  });

  test(
    'does not rebuild cost from a rounded average and clears a full sell',
    () {
      var account = AccountSnapshot.initial;
      final clock = DateTime.utc(2026, 12, 8);
      account = _buy(account, 'ITC', 3, 10001, 'a', clock);
      account = _buy(account, 'ITC', 1, 10002, 'b', clock);
      expect(account.holdingFor('ITC')!.costBasisPaise, 40005);
      expect(averageCostPaise(40005, 4), 10001);

      final partial = executeTrade(
        account: account,
        request: const PlaceOrderRequest(
          requestId: 'c',
          symbol: 'ITC',
          side: OrderSide.sell,
          quantity: 1,
        ),
        fillPricePaise: 10000,
        executedAt: clock,
      ) as Success<TradeOutcome>;
      final left = partial.value.snapshot.holdingFor('ITC')!;
      expect(left.quantity, 3);
      expect(left.costBasisPaise, 30004);

      final full = executeTrade(
        account: partial.value.snapshot,
        request: const PlaceOrderRequest(
          requestId: 'd',
          symbol: 'ITC',
          side: OrderSide.sell,
          quantity: 3,
        ),
        fillPricePaise: 10000,
        executedAt: clock,
      ) as Success<TradeOutcome>;
      expect(full.value.snapshot.holdingFor('ITC'), isNull);
      expect(full.value.snapshot.cashPaise, greaterThanOrEqualTo(0));
      expect(
        full.value.snapshot.orders.fold<int>(0, (sum, order) {
          return order.side == OrderSide.buy
              ? sum - order.totalPaise
              : sum + order.totalPaise;
        }),
        full.value.snapshot.cashPaise - initialCashPaise,
      );
    },
  );

  test('rejects insufficient cash, oversell, and exact limits', () {
    final clock = DateTime.utc(2026, 12, 8);
    final tooMuch = executeTrade(
      account: AccountSnapshot.initial,
      request: const PlaceOrderRequest(
        requestId: 'a',
        symbol: 'LT',
        side: OrderSide.buy,
        quantity: 100,
      ),
      fillPricePaise: 360050,
      executedAt: clock,
    );
    expect(tooMuch, isA<Err<TradeOutcome>>());
    expect(
      (tooMuch as Err<TradeOutcome>).failure,
      isA<InsufficientCashFailure>(),
    );

    final exact = _buy(AccountSnapshot.initial, 'ITC', 1000, 10000, 'a', clock);
    expect(exact.cashPaise, 0);
    final unowned = executeTrade(
      account: exact,
      request: const PlaceOrderRequest(
        requestId: 'b',
        symbol: 'ITC',
        side: OrderSide.sell,
        quantity: 1001,
      ),
      fillPricePaise: 10000,
      executedAt: clock,
    );
    expect(
      (unowned as Err<TradeOutcome>).failure,
      isA<InsufficientQuantityFailure>(),
    );
    final sold = executeTrade(
      account: exact,
      request: const PlaceOrderRequest(
        requestId: 'c',
        symbol: 'ITC',
        side: OrderSide.sell,
        quantity: 1000,
      ),
      fillPricePaise: 10000,
      executedAt: clock,
    ) as Success<TradeOutcome>;
    expect(sold.value.snapshot.holdings, isEmpty);
    expect(sold.value.snapshot.cashPaise, initialCashPaise);
  });
}

AccountSnapshot _buy(
  AccountSnapshot account,
  String symbol,
  int quantity,
  int price,
  String id,
  DateTime time,
) {
  final result = executeTrade(
    account: account,
    request: PlaceOrderRequest(
      requestId: id,
      symbol: symbol,
      side: OrderSide.buy,
      quantity: quantity,
    ),
    fillPricePaise: price,
    executedAt: time,
  );
  return (result as Success<TradeOutcome>).value.snapshot;
}
