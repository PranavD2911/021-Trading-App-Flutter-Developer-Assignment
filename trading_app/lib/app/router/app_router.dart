import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app/app/router/home_shell.dart';
import 'package:trading_app/core/constants/stock_universe.dart';
import 'package:trading_app/features/holdings/presentation/pages/holdings_page.dart';
import 'package:trading_app/features/market/presentation/pages/market_page.dart';
import 'package:trading_app/features/orders/presentation/pages/orders_page.dart';
import 'package:trading_app/features/trading/domain/entities/order_receipt.dart';
import 'package:trading_app/features/trading/presentation/bloc/ticket_bloc.dart';
import 'package:trading_app/features/trading/presentation/pages/confirmation_page.dart';
import 'package:trading_app/features/trading/presentation/pages/ticket_page.dart';
import 'package:trading_app/features/watchlist/presentation/pages/watchlist_page.dart';

GoRouter createAppRouter({
  required TicketBloc Function(String symbol) createTicketBloc,
}) {
  return GoRouter(
    initialLocation: '/watchlist',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return HomeShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/watchlist',
                builder: (context, state) => const WatchlistPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/market',
                builder: (context, state) => const MarketPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/holdings',
                builder: (context, state) => const HoldingsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/orders',
                builder: (context, state) => const OrdersPage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/ticket/:symbol',
        builder: (context, state) {
          final symbol = state.pathParameters['symbol'] ?? '';
          if (!StockUniverse.contains(symbol)) {
            return UnknownSymbolPage(symbol: symbol);
          }
          return BlocProvider(
            create: (_) => createTicketBloc(symbol),
            child: const TicketPage(),
          );
        },
      ),
      GoRoute(
        path: '/confirmation',
        builder: (context, state) {
          final extra = state.extra;
          final receipt = extra is OrderReceipt ? extra : null;
          return ConfirmationPage(receipt: receipt);
        },
      ),
    ],
  );
}
