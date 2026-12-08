import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/constants/stock_universe.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/widgets/build_tracker.dart';
import 'package:trading_app/features/market/domain/entities/market_rate.dart';
import 'package:trading_app/features/market/presentation/bloc/market_bloc.dart';
import 'package:trading_app/features/market/presentation/pages/market_page.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeMarketRepository market;
  late MarketBloc bloc;
  late Map<String, int> builds;

  tearDown(() async {
    await bloc.close();
    market.dispose();
  });

  /// Blocs are created inside the test so their streams share the test's
  /// fake-async zone. A bloc created in setUp never delivers state to widgets.
  Future<void> pumpMarket(WidgetTester tester) async {
    market = FakeMarketRepository();
    bloc = MarketBloc(market);
    builds = <String, int>{};
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: BlocProvider.value(
          value: bloc,
          child: BuildTracker(
            onBuild: (key) => builds[key] = (builds[key] ?? 0) + 1,
            child: const MarketPage(),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('shows all ten stocks and flashes only the ticked symbol', (
    tester,
  ) async {
    await pumpMarket(tester);
    for (final symbol in StockUniverse.symbols) {
      expect(find.text(symbol), findsOneWidget);
      expect(find.byKey(Key('ltp-$symbol')), findsOneWidget);
      expect(find.byKey(Key('change-$symbol')), findsOneWidget);
      expect(find.byKey(Key('change-pct-$symbol')), findsOneWidget);
    }
    expect(find.textContaining('Simulated trading'), findsOneWidget);
    expect(find.byKey(const Key('flash-RELIANCE-none')), findsOneWidget);

    final relianceBuilds = builds['RELIANCE'];
    final tcsBuilds = builds['TCS'];
    market.setLtp('RELIANCE', 145100);
    await tester.pump();
    await tester.pump();
    expect(find.text(formatInrPaise(145100)), findsOneWidget);
    expect(builds['RELIANCE'], greaterThan(relianceBuilds!));
    expect(builds['TCS'], tcsBuilds);
    expect(find.byKey(const Key('flash-RELIANCE-up')), findsOneWidget);
    expect(find.textContaining('+'), findsWidgets);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.byKey(const Key('flash-RELIANCE-none')), findsOneWidget);

    market.setLtp('RELIANCE', 145100);
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('flash-RELIANCE-none')), findsOneWidget);

    market.setLtp('RELIANCE', 145080);
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('flash-RELIANCE-down')), findsOneWidget);
    expect(find.text('+₹0.30'), findsOneWidget);
  });

  testWidgets('stress chip is reachable and does not rebuild every row', (
    tester,
  ) async {
    await pumpMarket(tester);
    final before = Map<String, int>.from(builds);
    await tester.tap(find.byKey(const Key('rate-stress')));
    await tester.pump();
    await tester.pump();
    expect(market.rate, MarketRate.stress);
    expect(bloc.state.rate, MarketRate.stress);
    for (final symbol in StockUniverse.symbols) {
      expect(builds[symbol], before[symbol]);
    }
  });
}
