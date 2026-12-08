# Implementation plan — 021 Trading App

This plan is the working contract for the simulated trading app. `ACCEPTANCE_CHECKLIST.md` stays the acceptance contract. Boxes there are checked only after a real verification run, recorded in `VERIFICATION_REPORT.md`.

## Current workspace

- Flutter stable 3.50.2 / Dart 3.14.2.
- The starter app was the default counter sample and did not compile (`material_ui` import and invalid `colorScheme` syntax). It is replaced by this app.
- Host for this implementation: Windows. Connected targets at planning time: Windows desktop, Chrome, Edge. No Android emulator or device was attached.

## Architecture

Feature-first Clean Architecture:

- **Domain** is pure Dart. It owns entities, repository contracts, and business rules (money, trade math, holdings projection, watchlist name policy, price walk). It does not import Flutter, SQLite, BLoC, or GetIt.
- **Data** implements those contracts with SQLite (`sqflite`) and the single mock price feed.
- **Presentation** uses event-driven BLoC only. Widgets render state and send events. `BlocSelector` limits rebuilds to the quote or row that changed.

One-line use-case wrappers that only forward to a repository are not added. The domain services are the business rules, and repository methods are the application operations blocs call. GetIt is used only from `lib/app/di/injection.dart` and `TradingApp`.

Trading owns the wallet, holdings, and orders. Holdings and Orders read that account snapshot. They do not keep a second database or recompute trades.

## Phases

1. **Foundation.** Theme, router, DI, SQLite schema, paise helpers, typed failures.
2. **Market.** One shared mock feed, `MarketBloc`, Market screen, deterministic feed tests.
3. **Watchlist.** Multiple lists, reorder, persistence, live row binding.
4. **Trading.** Atomic buy/sell, ticket, confirmation, order history, accounting tests.
5. **Holdings.** Consistent projection, sort, live P&L, aggregate tests.
6. **Verification.** Format, analyze, unit/widget/integration tests, Windows smoke run, Android APK if the SDK is present. Profile-mode Android frame timelines stay unchecked when no device is available.

## Product rules

- Tradeable symbols, and only these: RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, AXISBANK.
- Mock session opens at the suggested reference prices. Reference close stays fixed until the process exits. Live prices are not stored in SQLite and reset on the next launch. Cash, holdings, orders, and watchlists persist.
- Wallet seeds to ₹1,00,000 (10,000,000 paise) once, inside SQLite `onCreate`. Restart does not reseed. The default watchlist "My Watchlist" is created in that same first-run seed. Deleting it stays deleted.
- No brokerage, tax, leverage, short selling, or limit orders. A sell credits `quantity × fill price` to cash.
- Watchlist names are trimmed, must be non-empty, max 40 characters, and unique case-insensitively.
- Quantity is a positive whole number from 1 to 100,000. Fractional text is rejected, not rounded.
- Order amount, cash, cost basis, and P&L use integer paise. Products that do not fit in 62 bits are rejected.
- Partial sell allocated cost = round half away from zero of `oldCost × soldQty / oldQty`. Full sell allocates the entire remaining cost. The leftover paise stay in the remaining cost basis. Average cost is rounded only for display and is never multiplied back into the books.
- P&L % uses the same rounded ratio. A zero cost basis displays "—" and never divides.
- Holdings default sort is unrealized P&L amount, high to low, with symbol A–Z as the tie-break. Other sorts: symbol A–Z, current value high to low (same tie-break). Portfolio P&L % is total P&L / total invested, not an average of row percentages. Cash is excluded.
- Normal feed: one symbol every 100 ms, round-robin (about 1 tick/second/stock). Stress: one symbol every 20 ms (5 ticks/second/stock, 50 ticks/second overall). Switching rate cancels the single timer and starts one replacement. Background (`paused` / `hidden`) pauses that timer; resume arms the same producer again. Execution always reads the repository cache, not a widget value.

## Persistence

SQLite schema version 1 with foreign keys:

- `watchlists(id, name)`
- `watchlist_items(watchlist_id, symbol, position)` unique per list, cascade delete
- `wallet(id = 1, cash_paise)`
- `holdings(symbol, qty, cost_basis_paise)`
- `orders(id, side, symbol, qty, fill_price_paise, total_paise, timestamp_ms, resulting_cash_paise, seq)`
- `preferences(key, value)` for the active watchlist id

Watchlist membership replaces and order writes commit inside one transaction. A thrown error rolls the transaction back and does not publish a new in-memory snapshot.

## UI

Material 3 dark theme. Bottom navigation: Watchlist, Market, Holdings, Orders. Ticket and confirmation are full-screen routes. Every screen shows "Simulated trading — no real money". Gain/loss uses green, red, and an explicit sign. Market rows flash against the previous tick only after the first mount.

## Tests

- Unit: money, trade calculator, holdings projection, price walk, feed rate and lifecycle.
- Data: temporary SQLite file for seed-once, reorder, cascade, atomic trade, and rollback.
- BLoC: market, watchlist, ticket, holdings.
- Widget: isolated quote rebuilds, flash direction, ticket validation, holdings sort, responsive constraints.
- Integration: end-to-end flow through the real app, with bounded pumps because the feed timer never settles.

## Out of scope

Authentication, network market data, charts, brokerage, and web as a supported target. Windows/Linux use `sqflite_common_ffi` only so the same schema can run on a desktop toolchain; Android and iOS keep the `sqflite` plugin.
