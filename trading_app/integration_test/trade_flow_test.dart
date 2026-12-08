import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:trading_app/app/di/injection.dart';
import 'package:trading_app/core/constants/trading_constants.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/data/repositories/mock_market_repository.dart';
import 'package:trading_app/features/orders/presentation/pages/orders_page.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';
import 'package:trading_app/main.dart';

import '../test/helpers/fakes.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('buy, partial sell, full sell, and rejected orders', (
    tester,
  ) async {
    final directory = await Directory.systemTemp.createTemp('trading_flow_');
    final clock = ManualClock(DateTime.utc(2026, 12, 8, 9));
    final market = MockMarketRepository(
      clock: clock,
      openedAt: clock.current,
      forcedDelta: (symbol, price, index) => 0,
    );
    addTearDown(() async {
      await getIt.reset();
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });

    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;

    runApp(
      BootstrapApp(
        start: () => configureDependencies(
          databasePath: p.join(directory.path, 'trading_app.db'),
          market: market,
          clock: clock,
          ids: SequentialIds(),
          startFeed: false,
        ),
      ),
    );
    await _until(tester, find.text('My Watchlist is empty'));

    await tester.tap(find.byKey(const Key('create-watchlist')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('watchlist-name-field')),
      'Ideas',
    );
    await tester.tap(find.byKey(const Key('watchlist-dialog-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Ideas is empty'), findsOneWidget);

    await tester.tap(find.byKey(const Key('add-stock')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pick-RELIANCE')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('RELIANCE'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quantity-field')), findsOneWidget);

    const price = 145050;
    const buyQuantity = 5;
    final buyTotal = price * buyQuantity;
    final cashAfterBuy = initialCashPaise - buyTotal;
    const cashAfterPartial = 9564850;
    const remainingCost = 435150;

    await tester.enterText(
      find.byKey(const Key('quantity-field')),
      '$buyQuantity',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('submit-order')));
    await _until(tester, find.byKey(const Key('confirm-qty')));
    expect(
      tester.widget<Text>(find.byKey(const Key('confirm-qty'))).data,
      '$buyQuantity',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('confirm-price'))).data,
      formatInrPaise(price),
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('confirm-cash'))).data,
      formatInrPaise(cashAfterBuy),
    );

    await tester.tap(find.byKey(const Key('back-to-holdings')));
    await _until(tester, find.byKey(const Key('summary-invested')));
    expect(
      tester.widget<Text>(find.byKey(const Key('summary-invested'))).data,
      formatInrPaise(buyTotal),
    );
    expect(find.text('Qty $buyQuantity'), findsOneWidget);

    await tester.tap(find.byKey(const Key('holding-row-RELIANCE')));
    await _until(tester, _sellButton);
    await tester.tap(_sellButton);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('quantity-field')), '2');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('submit-order')));
    await _until(tester, find.byKey(const Key('confirm-qty')));
    expect(tester.widget<Text>(find.byKey(const Key('confirm-qty'))).data, '2');
    expect(
      tester.widget<Text>(find.byKey(const Key('confirm-cash'))).data,
      formatInrPaise(cashAfterPartial),
    );

    await tester.tap(find.byKey(const Key('back-to-holdings')));
    await _until(tester, find.text('Qty 3'));
    expect(
      tester.widget<Text>(find.byKey(const Key('summary-invested'))).data,
      formatInrPaise(remainingCost),
    );
    expect(find.text('Qty 3'), findsOneWidget);

    await tester.tap(find.byKey(const Key('holding-row-RELIANCE')));
    await _until(tester, _sellButton);
    await tester.tap(_sellButton);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('quantity-field')), '3');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('submit-order')));
    await _until(tester, find.byKey(const Key('confirm-cash')));
    expect(
      tester.widget<Text>(find.byKey(const Key('confirm-cash'))).data,
      formatInrPaise(initialCashPaise),
    );

    await tester.tap(find.byKey(const Key('back-to-holdings')));
    await _until(tester, find.text('No holdings'));
    expect(find.text('Qty 3'), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(const Key('summary-invested'))).data,
      formatInrPaise(0),
    );

    await tester.tap(find.text('Orders'));
    await _until(tester, find.text('Buy RELIANCE'));
    expect(find.text('Sell RELIANCE'), findsNWidgets(2));
    final tiles = tester.widgetList<ListTile>(find.byType(ListTile)).toList();
    expect((tiles.first.title! as Text).data, 'Sell RELIANCE');

    await tester.tap(find.text('Market'));
    await _until(tester, find.text('RELIANCE'));
    await tester.tap(find.text('RELIANCE'));
    await _until(tester, find.byKey(const Key('quantity-field')));
    await tester.enterText(find.byKey(const Key('quantity-field')), '1.5');
    await tester.pump();
    expect(find.text('Enter a whole number of shares'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('submit-order')))
          .onPressed,
      isNull,
    );
    await tester.enterText(find.byKey(const Key('quantity-field')), '69');
    await tester.pump();
    expect(find.text('Not enough cash for this order'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('submit-order')))
          .onPressed,
      isNull,
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('available-cash'))).data,
      formatInrPaise(initialCashPaise),
    );

    await tester.tap(find.byType(BackButton));
    for (var attempt = 0; attempt < 50; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byKey(const Key('quantity-field')).evaluate().isEmpty) {
        break;
      }
    }
    expect(find.byKey(const Key('quantity-field')), findsNothing);

    await tester.tap(find.text('Orders'));
    await _until(tester, _orderTitle('Buy RELIANCE'));
    expect(_orderTitle('Sell RELIANCE'), findsNWidgets(2));
    expect(_orderTitle('Buy RELIANCE'), findsOneWidget);
  });
}

Finder _orderTitle(String title) {
  return find.descendant(
    of: find.byType(OrdersPage),
    matching: find.text(title),
  );
}

final _sellButton = find.descendant(
  of: find.byType(SegmentedButton<OrderSide>),
  matching: find.text('Sell'),
);

Future<void> _until(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 50; attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  fail('Timed out waiting for $finder');
}
