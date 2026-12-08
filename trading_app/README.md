# Simulated Trading

A small simulated trading app for the 021 Flutter developer assignment. It is not connected to a broker. Prices are mock data, orders never leave the device, and the screen is labeled **Simulated trading — no real money**.

## Prerequisites

- Flutter stable 3.50.2 (Dart 3.14.2), or a later stable release that still resolves this lockfile
- Windows, Android, or iOS. Desktop uses SQLite through `sqflite_common_ffi`. Android and iOS use the `sqflite` plugin
- No API keys, backend, or extra configuration

## Run

From `trading_app/`:

```bash
flutter pub get
flutter run
```

On this machine the available targets are Windows, Chrome, and Edge. A phone or emulator is optional. The debug Android package builds with:

```bash
flutter build apk --debug
```

The Windows debug executable is `build/windows/x64/runner/Debug/trading_app.exe`.

## What you can do

Bottom navigation has four destinations.

- **Watchlist.** Create, rename, and delete lists. Add any of the ten symbols, drag to reorder, and remove a row. The same symbol may sit on more than one list. An empty list and a missing list both have an empty state.
- **Market.** All ten symbols with last traded price, session change, and session change percent. Normal, Stress, and Extreme share one feed. A row flashes green or red against the previous tick. Tap a row to open the ticket.
- **Holdings.** Quantity, average cost, live value, and unrealized P&L. Sort by P&L, symbol, or current value. The summary is the sum of the rows at one quote revision.
- **Orders.** Successful orders, newest first. Rejected attempts are not stored.

Buy and sell fill at the latest price at the moment the repository accepts the order. The confirmation screen keeps that receipt.

## Architecture

Feature-first Clean Architecture. Domain code is pure Dart: no Flutter, SQLite, BLoC, or GetIt. Repositories are the operations the blocs call. There are no one-line use-case wrappers and no bloc-to-bloc calls.

```text
lib/
  main.dart                 bootstrap, loading, and database-open retry
  app/                      theme, router, GetIt composition, lifecycle
  core/                     money, SQLite, errors, shared widgets
  features/market           one mock feed, MarketBloc, market page
  features/watchlist        lists, membership, order
  features/trading          wallet, holdings, orders, ticket, confirmation
  features/holdings         projection and holdings page
  features/orders           order history page
```

GetIt is created in `configureDependencies` and is not read from widgets or blocs. `go_router` owns navigation. `Trading` owns the account. Holdings and Orders read that account repository and the market repository. Blocs subscribe in a microtask after construction and only change state inside event handlers.

## Money

Authoritative amounts are integer paise. One rupee is 100 paise. Display formatting is the only place a decimal appears. Products that would not fit in a signed 62-bit integer are rejected. Display ratios use half-away-from-zero rounding. Average cost is shown to the user and is never multiplied back into a cost basis.

A partial sell allocates cost with `roundHalfAwayFromZero(oldCost × soldQty / oldQty)`. A full sell removes the remaining cost, including a one-paise residual. P&L percent is hundredths of a percent (`15.52%` is `1552`) via `pnl × 10000 / cost`. A zero cost formats as an em dash, never `NaN`. Portfolio percent is total P&L divided by total invested cost, not an average of the row percents. Cash is not part of that denominator.

Worked example, starting from ₹1,00,000.00 (10,000,000 paise):

| Step | Result |
| --- | --- |
| Buy 3 @ ₹100.10 and 2 @ ₹110.20 | 5 shares, cost ₹520.70, average ₹104.14 |
| Mark at ₹120.30 | value ₹601.50, P&L ₹80.80, 15.52% |
| Sell 2 @ ₹120.30 | proceeds ₹240.60, 3 shares left, cost ₹312.42, cash ₹99,719.90 |

A second example keeps the unrounded basis: buy 3 @ ₹100.01 and 1 @ ₹100.02. Cost is ₹400.05. The displayed average is ₹100.01, and `4 × ₹100.01` is not the cost.

## Market data

One `MockMarketRepository` is the only producer. Every screen reads it.

The universe and session reference closes are fixed:

| Symbol | Reference close |
| --- | --- |
| RELIANCE | ₹1,450.50 |
| TCS | ₹3,450.25 |
| INFY | ₹1,520.75 |
| HDFCBANK | ₹1,700.50 |
| ICICIBANK | ₹1,250.25 |
| SBIN | ₹810.40 |
| ITC | ₹420.10 |
| LT | ₹3,600.50 |
| BHARTIARTL | ₹1,650.75 |
| AXISBANK | ₹1,120.30 |

The session opens with last price equal to the reference close. Ticks walk 1–12 basis points, about one tick in ten is unchanged, and prices stay between ₹1.00 and ₹1,00,000.00. Prices are not written to SQLite and reset when the process starts.

Normal mode fires one symbol every 100 ms, round-robin, so each symbol is about 1 Hz and the feed is 10 Hz. Stress mode fires every 20 ms: 5 Hz per symbol and 50 Hz combined. Extreme mode fires every 10 ms: 10 Hz per symbol and 100 Hz combined. `setRate` cancels the single timer and arms one replacement. The app pauses the timer when the lifecycle is `paused` or `hidden`, and resumes it only if the feed had been started.

A new subscriber receives the current snapshot inside `listen`, then later ticks. The cache is updated before listeners are called. Quote instances that did not tick are reused, so a selector for another symbol does not rebuild.

Session change compares the last price with the reference close. The flash compares the last price with the previous tick, and an unchanged price does not flash.

## Persistence

SQLite schema version 1. Tables: `watchlists`, `watchlist_items`, `wallet`, `holdings`, `orders`, `preferences`. Foreign keys are on. A new database seeds the wallet at ₹1,00,000.00 and one empty list named My Watchlist, once. Deleting that list does not recreate it. Restarting does not reset cash.

Watchlist membership is replaced in one transaction. A trade updates cash, the holding, and the order in one transaction. The fill price is read from the in-memory quote inside the account lock before any await. A failed transaction rolls back. Replaying the same order request id returns the original receipt.

On Android and iOS the file is `trading_app.db` under the platform database directory. On Windows and Linux it is `.dart_tool/trading_app/trading_app.db` next to the working directory. If opening the file fails, the bootstrap screen offers retry and does not delete the file.

## Performance

The market list is a fixed list of ten row widgets. Each row selects only its own `Quote`. Holdings rows do the same, and a sort that does not change a row reuses that row object so `BlocSelector` skips it. The summary is a separate selector. Stress mode does not rebuild rows whose quotes did not change.

These choices are covered by widget tests that count builds. Those tests use the widget binding's clock. They are not device frame times.

Debug and profile builds show a market panel, `Ticks/s`, per-stock tick counts, UI and raster averages and maxima, janky frame count, and a rebuild total. A frame is counted as janky when its UI or raster duration exceeds 16.667 ms. The tick rate uses the wall clock. Release builds omit the panel. Do not treat a debug session as a profile result.

To record a profile timeline:

```bash
flutter run --profile -d <device-id>
```

Open the DevTools URL printed by that command, choose Performance, and record while scrolling Market and Holdings in Normal, Stress, and Extreme. The on-screen panel is a live summary; the DevTools chart is the frame timeline.

`material_ui` stays. Flutter 3.50 deprecates `package:flutter/material.dart` and points imports at `package:material_ui/material_ui.dart`.

## Tests

```bash
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter test integration_test -d windows
```

`flutter test` runs the unit, repository, BLoC, and widget tests. `flutter test integration_test -d windows` launches the debug executable twice: once to open Market and toggle Normal and Stress, and once to buy and sell through the UI on a frozen feed. Widget-test clocks are not device frame times. Profile frame timelines are recorded only with `flutter run --profile`.

## Assumptions and limits

- No brokerage, tax, leverage, short selling, or limit orders
- Sell credits the full proceeds to cash
- Quantity is a whole number from 1 to 100,000
- Watchlist names are trimmed, non-empty, at most 40 characters, and unique ignoring case
- Only the ten symbols above can be stored
- Chrome and Edge are not a supported trading target; use Windows or a phone

## Submission items left to you

Git history, a public GitHub repository, the walkthrough video, and the assignment form are not produced by the app. The deadline in the checklist is Friday 11 December 2026.
