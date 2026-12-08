import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app/app/di/injection.dart';
import 'package:trading_app/app/market_lifecycle.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/diagnostics/session_probe.dart';
import 'package:trading_app/core/widgets/build_tracker.dart';
import 'package:trading_app/features/holdings/presentation/bloc/holdings_bloc.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/market/presentation/bloc/market_bloc.dart';
import 'package:trading_app/features/orders/presentation/bloc/orders_bloc.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';

class TradingApp extends StatelessWidget {
  const TradingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: getIt<MarketBloc>()),
        BlocProvider.value(value: getIt<WatchlistBloc>()),
        BlocProvider.value(value: getIt<HoldingsBloc>()),
        BlocProvider.value(value: getIt<OrdersBloc>()),
      ],
      child: _InstrumentedApp(
        market: getIt<MarketDataRepository>(),
        child: MarketLifecycleBinder(
          repository: getIt<MarketDataRepository>(),
          child: MaterialApp.router(
            title: 'Simulated Trading',
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(),
            routerConfig: getIt<GoRouter>(),
          ),
        ),
      ),
    );
  }
}

class _InstrumentedApp extends StatefulWidget {
  const _InstrumentedApp({required this.market, required this.child});

  final MarketDataRepository market;
  final Widget child;

  @override
  State<_InstrumentedApp> createState() => _InstrumentedAppState();
}

class _InstrumentedAppState extends State<_InstrumentedApp> {
  SessionProbe? _probe;

  @override
  void initState() {
    super.initState();
    if (!kReleaseMode) {
      _probe = SessionProbe(widget.market);
    }
  }

  @override
  void dispose() {
    _probe?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final probe = _probe;
    if (probe == null) {
      return widget.child;
    }
    return SessionProbeScope(
      probe: probe,
      child: BuildTracker(onBuild: probe.noteRebuild, child: widget.child),
    );
  }
}
