import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';

/// Debug and profile counters. Release builds do not construct this.
///
/// Tick timing uses [DateTime.now], so the ticks-per-second figure is wall
/// clock time. It is not a fake-async result.
class SessionProbe {
  SessionProbe(MarketDataRepository market) {
    _subscription = market.watch().listen(_onSnapshot);
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  static const frameBudget = Duration(microseconds: 16667);

  StreamSubscription<MarketSnapshot>? _subscription;
  MarketSnapshot? _previous;
  final List<DateTime> _tickTimes = <DateTime>[];
  final Map<String, int> ticksBySymbol = <String, int>{};
  final Map<String, int> rebuilds = <String, int>{};

  int frameCount = 0;
  int jankyFrames = 0;
  Duration uiSum = Duration.zero;
  Duration rasterSum = Duration.zero;
  Duration uiMax = Duration.zero;
  Duration rasterMax = Duration.zero;

  int get ticksInLastSecond => _tickTimes.length;

  Duration get averageUi =>
      frameCount == 0 ? Duration.zero : uiSum ~/ frameCount;

  Duration get averageRaster =>
      frameCount == 0 ? Duration.zero : rasterSum ~/ frameCount;

  void noteRebuild(String key) {
    rebuilds[key] = (rebuilds[key] ?? 0) + 1;
  }

  void _onSnapshot(MarketSnapshot snapshot) {
    final previous = _previous;
    _previous = snapshot;
    if (previous == null || previous.revision == snapshot.revision) {
      return;
    }
    final now = DateTime.now();
    var changed = false;
    for (final quote in snapshot.quotes.values) {
      final before = previous.quoteFor(quote.symbol);
      if (before == null || before.sequence != quote.sequence) {
        ticksBySymbol[quote.symbol] = (ticksBySymbol[quote.symbol] ?? 0) + 1;
        changed = true;
      }
    }
    if (!changed) {
      return;
    }
    _tickTimes.add(now);
    _tickTimes.removeWhere(
      (time) => now.difference(time) > const Duration(seconds: 1),
    );
  }

  void _onTimings(List<FrameTiming> timings) {
    for (final timing in timings) {
      frameCount += 1;
      final ui = timing.buildDuration;
      final raster = timing.rasterDuration;
      uiSum += ui;
      rasterSum += raster;
      if (ui > uiMax) {
        uiMax = ui;
      }
      if (raster > rasterMax) {
        rasterMax = raster;
      }
      if (ui > frameBudget || raster > frameBudget) {
        jankyFrames += 1;
      }
    }
  }

  void dispose() {
    _subscription?.cancel();
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
  }
}

class SessionProbeScope extends InheritedWidget {
  const SessionProbeScope({
    required this.probe,
    required super.child,
    super.key,
  });

  final SessionProbe probe;

  static SessionProbe? maybeOf(BuildContext context) {
    final scope = context
        .getElementForInheritedWidgetOfExactType<SessionProbeScope>()
        ?.widget;
    return scope is SessionProbeScope ? scope.probe : null;
  }

  @override
  bool updateShouldNotify(SessionProbeScope oldWidget) =>
      oldWidget.probe != probe;
}
