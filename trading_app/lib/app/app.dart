import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app/app/di/injection.dart';
import 'package:trading_app/app/market_lifecycle.dart';
import 'package:trading_app/app/theme/app_theme.dart';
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
      child: MarketLifecycleBinder(
        repository: getIt<MarketDataRepository>(),
        child: MaterialApp.router(
          title: 'Simulated Trading',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          routerConfig: getIt<GoRouter>(),
        ),
      ),
    );
  }
}
