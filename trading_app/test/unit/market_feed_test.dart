import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/stock_universe.dart';
import 'package:trading_app/core/constants/trading_constants.dart';
import 'package:trading_app/features/market/data/repositories/mock_market_repository.dart';
import 'package:trading_app/features/market/domain/entities/market_rate.dart';
import 'package:trading_app/features/market/domain/services/price_walk.dart';

void main() {
  test(
    'seed lists exactly the ten assignment symbols at their reference close',
    () {
      final repo = MockMarketRepository(random: Random(1));
      addTearDown(repo.dispose);
      expect(repo.current.quotes.keys.toSet(), StockUniverse.symbols.toSet());
      for (final stock in StockUniverse.stocks) {
        final quote = repo.quoteFor(stock.symbol)!;
        expect(quote.ltpPaise, stock.referenceClosePaise);
        expect(quote.referenceClosePaise, stock.referenceClosePaise);
        expect(quote.previousLtpPaise, stock.referenceClosePaise);
        expect(quote.ltpPaise, greaterThan(0));
      }
    },
  );

  test('subscribers receive the current snapshot and then each tick', () {
    final repo = MockMarketRepository(
      random: Random(1),
      forcedDelta: (symbol, price, index) => symbol == 'RELIANCE' ? 25 : -10,
    );
    addTearDown(repo.dispose);
    final revisions = <int>[];
    final subscription = repo.watch().listen((snapshot) {
      expect(identical(repo.current, snapshot), isTrue);
      revisions.add(snapshot.revision);
    });
    expect(revisions, [0]);
    repo.advance();
    final reliance = repo.quoteFor('RELIANCE')!;
    expect(
      reliance.ltpPaise,
      StockUniverse.find('RELIANCE')!.referenceClosePaise + 25,
    );
    expect(
      reliance.previousLtpPaise,
      StockUniverse.find('RELIANCE')!.referenceClosePaise,
    );
    expect(
      reliance.referenceClosePaise,
      StockUniverse.find('RELIANCE')!.referenceClosePaise,
    );
    expect(reliance.tickedUp, isTrue);
    expect(revisions, [0, 1]);
    repo.advance();
    final tcs = repo.quoteFor('TCS')!;
    expect(tcs.tickedDown, isTrue);
    expect(
      tcs.referenceClosePaise,
      StockUniverse.find('TCS')!.referenceClosePaise,
    );
    subscription.cancel();
  });

  test('unchanged ticks do not count as a direction', () {
    final repo = MockMarketRepository(
      random: Random(1),
      forcedDelta: (symbol, price, index) => 0,
    );
    addTearDown(repo.dispose);
    repo.advance();
    final quote = repo.quoteFor('RELIANCE')!;
    expect(quote.ltpPaise, quote.previousLtpPaise);
    expect(quote.tickedUp, isFalse);
    expect(quote.tickedDown, isFalse);
    expect(quote.sequence, 1);
  });

  test('random walk stays positive and moves both ways', () {
    final random = Random(7);
    var price = 145050;
    var sawUp = false;
    var sawDown = false;
    for (var i = 0; i < 400 && !(sawUp && sawDown); i++) {
      final next = nextMockPrice(price: price, random: random);
      if (next > price) {
        sawUp = true;
      }
      if (next < price) {
        sawDown = true;
      }
      expect(next, inInclusiveRange(minimumPricePaise, maximumPricePaise));
      price = next;
    }
    expect(sawUp, isTrue);
    expect(sawDown, isTrue);
  });

  test(
    'normal and stress rates use one timer and match the documented cadence',
    () {
      fakeAsync((async) {
        final repo = MockMarketRepository(random: Random(1));
        repo.start();
        async.elapse(const Duration(seconds: 1));
        expect(repo.current.revision, 10);
        for (final symbol in StockUniverse.symbols) {
          expect(repo.ticksFor(symbol), 1);
        }

        repo.setRate(MarketRate.stress);
        async.elapse(const Duration(seconds: 1));
        expect(repo.current.revision, 60);
        for (final symbol in StockUniverse.symbols) {
          expect(repo.ticksFor(symbol), 6);
        }

        repo.setRate(MarketRate.extreme);
        async.elapse(const Duration(seconds: 1));
        expect(repo.current.revision, 160);
        for (final symbol in StockUniverse.symbols) {
          expect(repo.ticksFor(symbol), 16);
        }

        const rates = <MarketRate>[
          MarketRate.normal,
          MarketRate.stress,
          MarketRate.extreme,
        ];
        for (var i = 0; i < 20; i++) {
          repo.setRate(rates[i % rates.length]);
        }
        repo.setRate(MarketRate.stress);
        final before = repo.current.revision;
        async.elapse(const Duration(milliseconds: 200));
        expect(repo.current.revision - before, 10);
        expect(repo.isRunning, isTrue);

        repo.pause();
        final paused = repo.current.revision;
        async.elapse(const Duration(seconds: 1));
        expect(repo.current.revision, paused);
        expect(repo.isRunning, isFalse);
        repo.resume();
        async.elapse(const Duration(milliseconds: 20));
        expect(repo.current.revision, paused + 1);
        repo.resume();
        async.elapse(const Duration(milliseconds: 20));
        expect(repo.current.revision, paused + 2);

        repo.dispose();
        final stopped = repo.current.revision;
        async.elapse(const Duration(seconds: 1));
        expect(repo.current.revision, stopped);
      });
    },
  );
}
