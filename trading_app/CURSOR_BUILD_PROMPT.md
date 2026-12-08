# Cursor master build prompt — 021 Trading App

You are a senior Flutter engineer. Build a complete, review-ready simulated trading app for the 021 Trading App Flutter Developer Assignment, due Friday 11 December 2026. Work directly in the current repository using Cursor Agent mode. Implement the code, not just a plan or sample snippets. Treat `ACCEPTANCE_CHECKLIST.md` as the acceptance contract; keep unchecked items open until verified. If the original assignment PDF is available, its requirements take precedence over implementation preferences in this prompt.

## 1. Scope and constraints

- Use the installed Flutter stable channel, Dart null safety, feature-first Clean Architecture, and event-driven BLoC (`flutter_bloc`, not Cubit/Provider/GetX for feature state).
- No real backend, real money, authentication, API keys, paid services, or external market API. The app must run on an Android device/emulator with `flutter pub get` and `flutter run`, without configuration beyond a standard Flutter toolchain. Keep iOS-compatible code where practical; do not claim iOS or other platform support without verification. SQLite via `sqflite` is chosen for Android/iOS; web/Windows are not required by this implementation plan.
- Build Watchlist, Live Prices Mimic (Market), Buy/Sell Ticket, Holdings; include a simple order history view and confirmation screen. Display a clear “Simulated trading” label.
- The following are the only tradeable stocks, with suggested mock starting prices (not real quotations):

| Symbol | Starting LTP / reference close (INR) |
|---|---:|
| RELIANCE | 1450.50 |
| TCS | 3450.25 |
| INFY | 1520.75 |
| HDFCBANK | 1700.50 |
| ICICIBANK | 1250.25 |
| SBIN | 810.40 |
| ITC | 420.10 |
| LT | 3600.50 |
| BHARTIARTL | 1650.75 |
| AXISBANK | 1120.30 |

- Initialize wallet to ₹1,00,000 exactly once on a fresh database. Initially empty holdings and order history; optionally create one empty default watchlist named “My Watchlist” only on first launch. Never reseed deleted watchlists or reset wallet on restart. No leverage, brokerage, tax, short selling or limit orders; document these assumptions. Selling credits proceeds to cash (implementation assumption consistent with simulated market trading).

## 2. Engineering conventions and architecture

Use compatible package releases resolved by `flutter pub add` / `flutter pub get`, not invented version pins. Recommended dependencies: flutter_bloc, equatable, get_it, sqflite, path, go_router, intl, bloc_concurrency (where event serialization is needed). Dev dependencies: bloc_test, mocktail, sqflite_common_ffi for host-side database tests if useful, integration_test from the Flutter SDK, flutter_lints. Commit pubspec.lock. Avoid unnecessary code generation and dependency bloat.

Suggested structure (adjust only for clear reasons, preserving boundaries):

```text
lib/
  main.dart
  app/
    app.dart
    di/injection.dart
    router/app_router.dart
    theme/app_theme.dart
  core/
    errors/
    database/
    money/
    constants/
    widgets/
  features/
    market/
      domain/{entities,repositories,usecases}/
      data/{datasources,models,repositories}/
      presentation/{bloc,pages,widgets}/
    watchlist/
      domain/{entities,repositories,usecases}/
      data/{datasources,models,repositories}/
      presentation/{bloc,pages,widgets}/
    trading/
      domain/{entities,repositories,usecases}/
      data/{datasources,models,repositories}/
      presentation/{bloc,pages,widgets}/
    holdings/
      domain/{entities,repositories,usecases}/
      presentation/{bloc,pages,widgets}/
    orders/
      presentation/{bloc,pages,widgets}/
test/
  unit/
  bloc/
  widget/
  data/
integration_test/
```

Trading owns the wallet/holding/order transaction and exposes domain-level read contracts for Holdings and Orders; use shared trading read models/contracts rather than duplicating databases or business logic. No empty folders or ceremonial classes just for architecture. Keep domain pure Dart, no Flutter widgets, SQLite, BLoC or service locator imports. Presentation depends on domain, not concrete data sources. Data implements domain repository interfaces and maps database models to entities. Constructor injection; GetIt only in composition root. BLoCs use cases/repository contracts, not other BLoCs directly. Use immutable state, stable identities, Equatable where useful, typed failures, meaningful names, reusable widgets, explicit subscription/timer disposal. Use BlocListener for one-off navigation/messages, BlocSelector/buildWhen for selective rendering. No business logic in widgets or SQL queries in BLoCs. Do not introduce empty placeholder screens or fake success paths.

## 3. Feature 2 first: shared mock market data

Implement a single application-scoped MarketDataRepository and one underlying mock producer. Initialize one price cache for all 10 symbols. A tick contains symbol, LTP in integer paise, fixed session reference close in paise, previous LTP in paise, timestamp and monotonically increasing sequence (or equivalent). Expose current synchronous immutable snapshot, a broadcast stream of changes, and a latest-plus-updates observation contract that cannot lose the latest value between subscription and snapshot. Keep cache updated before publishing. Use a positive minimum price and bounded random walk with both directions; injectable clock/random or fake feed for deterministic tests. Default ~1 tick/sec/stock; stress mode >=5 ticks/sec/stock (>=50 aggregate), e.g. one symbol tick every 20ms in round-robin, with varied price movement. Rate switch must cancel/reconfigure the producer, not start another timer. Never create a feed per screen, row or subscriber.

MarketBloc is application-scoped and exposes immutable symbol-keyed quote snapshots; one shared instance feeds market rows and watchlist rows using per-symbol selectors. WatchlistBloc owns only watchlist structure; do not emit full watchlist states for every tick. TicketBloc observes only selected symbol and trading-account changes; HoldingsBloc derives rows and summary from consistent market/account snapshots. Order execution reads the authoritative repository cache, never a possibly throttled UI state. UI-only coalescing to a bounded frame-friendly cadence is allowed if final latest values are never lost; keep actual execution prices unthrottled and do not introduce independently delayed price stores. Use snapshot-consistent holdings aggregation; do not display an aggregate calculated from a different revision than visible rows. Same symbol in any view uses the same source. If app/tab backgrounding is handled, resume with latest snapshot, avoid duplicate timers/subscriptions and document lifecycle behavior.

Market UI: all ten stocks, symbol, LTP, signed change and signed change %, green/red brief update flash based on direction versus previous tick (not session gain/loss), no flash on identical ticks/initial mount. Day/session change = LTP - reference close, percent = change / reference close × 100. Keep reference close positive and fixed for simulated session. Stable symbol keys, row-level selection, lazy list builder, local flash animation with disposal, no full-page rebuild on each tick. No DB reads/writes for ticks. Add a clearly accessible Normal/Stress toggle (e.g. app bar or Settings). Use DevTools/profile mode to measure responsiveness; debug-mode behavior alone is insufficient proof. Optional tick counter can aid verification if lightweight and separately rebuilt.

## 4. Feature 1: Watchlists

Create, rename, delete multiple lists with stable unique IDs, select active list, add stocks from a searchable or simple picker containing exactly the 10 stocks, prevent duplicate symbols within a list but permit same symbol in different lists. Validate trimmed nonempty names; choose and document case-insensitive uniqueness (optional UX decision). Confirm deletion; gracefully handle deleting active or last list, show creation CTA. Reorder via ReorderableListView (handle newIndex adjustment, stable ValueKey(symbol), persist exact order); remove via clear action. Row includes symbol, live LTP, signed change and %, opens ticket with stock prefilled. Removed rows no longer observe prices in that list; the shared feed must continue for other screens/lists. Show empty states for no watchlists and empty selected watchlist, plus retryable errors. Persist list names/IDs, ordered symbol memberships and active list selection (optional convenience), reload on cold start. Serialize mutations and update UI consistently after durable writes; do not silently lose failed changes. Test rapid reorder/remove/rename and persistence.

## 5. Feature 3: Trading ticket and order execution

Open from watchlist or holdings (market row may also open it). Preselect symbol and allow Buy/Sell side and positive whole-share quantity. Show live LTP, projected order value, available cash, held quantity and inline validation. Reject blank, nonnumeric, fractional, zero, negative, overflow/excessive quantity; parse strictly as positive decimal digits with documented safe bound (do not round a fractional quantity into an integer). Validate cash for buys and held quantity for sells; exact equality is allowed. Disable while submitting, guard double taps and duplicate submission IDs. Recalculate projected value on tick or input; retain form state on unrelated ticks. Revalidate against current LTP and current wallet/holding inside serialized execution, not merely the preview. Explain to user that final fill may differ from preview. Missing quote or database failure produces a clear error, no success navigation.

Atomic order flow: acquire serialized transaction/critical section, read current account, capture latest LTP once at execution acceptance before any subsequent await that could change the price used, validate at that price, compute resulting cash/holding/order, persist together in one SQLite transaction, then publish committed account snapshot and return immutable receipt. All calculations use that captured fill price even if a tick arrives while persisting. Rejected/failed orders must not mutate durable or in-memory account state. Serialize concurrent order submissions at repository level across ticket instances; use unique persisted order/request ID and idempotent handling where appropriate. UI guards alone are not sufficient.

- Buy: debit qty × execution LTP, create or increase holding quantity and total cost basis; weighted average is derived from cost basis / quantity.
- Sell: reject oversell, credit qty × execution LTP, decrease quantity and proportionally allocate cost basis (see money rules); remove row if qty becomes zero. Do not accidentally reset remaining average to market price. No short selling.
- Record order ID, symbol, side, quantity, execution LTP, exact total value, timestamp; include committed remaining cash on receipt if shown. Confirmation displays actual executed price and value, not live changing price. Offer navigation back to Market/Holdings. Order history shows persisted filled orders newest-first; no failed orders as filled. Persist cash, holdings, order history and committed results across restart.

## 6. Money and P&L rules (critical)

Use integer paise for stored prices, cash, cost basis, order amounts and profit/loss. E.g. ₹123.45 = 12345 paise. Never use double for authoritative money, never store formatted strings as money, never round average cost before multiplying. Enforce documented safe bounds on quantity and amounts within Dart/SQLite integer limits; use BigInt for intermediate products/ratio calculations where needed and validate before converting back. Use decimal/integer ratio helpers and explicit round-half-up for positive monetary ratios (consistent signed rounding for display). Format INR with two decimals, Indian grouping where practical. Percentages can be formatted using exact scaled integer ratios, or floating point strictly for display, never for cash validation or persisted accounting.

- Order amount = qty × fillLtpPaise.
- Buy new total cost = prior cost + order amount; new qty = prior qty + qty.
- Avg cost display = total cost / quantity, rounded for display only.
- Partial sell allocated cost = roundHalfUp(oldCost × soldQty / oldQty), remaining cost = oldCost - allocated cost. Full sell allocates all remaining cost. Document the possible one-paise allocation residual; this preserves exact total cost accounting rather than repeatedly rounding average price.
- Current value = qty × current LTP; unrealized P&L = current value - remaining total cost; P&L % = P&L / remaining cost × 100 (zero denominator => show 0% or dash consistently, never NaN/Infinity).
- Portfolio invested = sum remaining cost bases, current value = sum row current values, P&L = sum row P&L = current - invested. Portfolio P&L % is weighted by invested capital, not sum/average of individual percentages. Wallet cash and realized P&L are excluded from holdings aggregate.
- Test deterministic examples: buy 3 @ ₹100.10 and 2 @ ₹110.20 => qty 5, cost ₹520.70, avg ₹104.14. At LTP ₹120.30 => current ₹601.50, unrealized P&L ₹80.80, ~15.52%. Sell 2 @ ₹120.30 => proceeds ₹240.60, qty 3, remaining cost ₹312.42, cash ₹99,719.90 from starting ₹1,00,000. Buy 3 @ ₹100.01 then 1 @ ₹100.02 => cost ₹400.05, displayed avg ₹100.01; never recompute cost as 4 × rounded average. Test partial/full sale with indivisible cost basis and exact cash reconciliation.

## 7. Feature 4: Holdings

Display summary card (total invested, current value, total P&L INR and %). Rows show symbol, quantity, average cost, live LTP, current value, P&L INR and %. Default sort by P&L amount descending; support symbol ascending and current value descending, with stable symbol tie-breaker; label the choice. P&L sort must re-evaluate as prices tick (including rank crossing), not just on initial load; use stable symbol keys and update order only if sorted ID sequence changes. Row data should use per-symbol selectors or equivalent immutable row projections; unrelated rows should not rebuild when one quote changes and order is unchanged. Summary separately selects aggregate; when ranking changes structural list update is legitimate, preserve row identity and reasonable scrolling. Derive from one consistent immutable revision of account + market snapshot, no rereading DB on every tick. Holdings refresh immediately after committed Buy/Sell, remove when qty reaches zero. Tap row opens prefilled ticket. Empty state for no positions, zero totals. All 10 holdings should remain usable under stress. Persist only accounting fields, derive live fields; never persist stale LTP or P&L as authoritative holding values.

## 8. Persistence and UI

SQLite schema with migrations and foreign keys: watchlists(id,name), watchlist_items(watchlist_id,symbol,position, unique list+symbol), wallet(singleton id,cash_paise), holdings(symbol primary key,qty,cost_basis_paise), orders(id primary key, side,symbol,qty,fill_price_paise,total_paise, timestamp, optional resulting cash), optional preferences. Enforce appropriate constraints, cascade watchlist membership on delete, update order positions transactionally, handle startup/load/write failures, provide retry without data loss. On initialization load persisted account before trading, no destructive reset on error. Single account repository emits committed immutable snapshots. Test with a real temporary SQLite database and injected failure/rollback. No tick-triggered persistence.

Material 3 polished trading UI. Bottom nav: Watchlist, Market, Holdings, Orders (supporting view). Ticket and confirmation as routes. Theme: neutral light or dark professional palette, green gains, red losses, text/signs as non-color cues. Compact but legible rows, tabular numeric alignment, two-decimal amounts, accessible contrast/tap targets, proper safe areas, keyboard-safe ticket, no narrow-screen overflows; test increased font size. Provide loading, empty and error states where applicable. Keep animations brief and subtle; no unnecessary charts, login, or overbuilt features. Use local assets only if needed, no network dependency for runtime. No external setup or generated secrets.

## 9. Build and test in phases

1. Inspect workspace, existing Git status and Flutter toolchain. Scaffold only if necessary, preserve user changes. Create `IMPLEMENTATION_PLAN.md` and keep `ACCEPTANCE_CHECKLIST.md` as the acceptance contract. Set architecture, dependencies, theme, router, DI, database/money helpers.
2. Market feed + shared state + Market screen, with deterministic tick tests and rate/lifecycle checks.
3. Watchlist persistence, UI, reorder, cross-view live binding tests.
4. Atomic trade execution, ticket, wallet, receipt and order history; tests for validation, changed price, concurrency, failures and exact accounting.
5. Holdings and aggregate/sort logic, live UI and tests.
6. Integration, responsive UI, performance and submission docs. Follow every item in checklist.

After each phase, run relevant tests and `dart format`; at end run `flutter pub get`, `dart format --output=none --set-exit-if-changed lib test integration_test`, `flutter analyze`, `flutter test`, `flutter test integration_test` on supported device where available, `flutter build apk --debug` and smoke test with `flutter run`. If actual environment lacks Flutter/emulator or a command fails, state exact blocker and leave item unchecked. Never claim a test or profile run you did not execute. Do not delete existing tests or suppress errors to make results green. Run profile mode on a physical Android device if available, use DevTools frame timeline and rebuild tracking while scrolling at normal and stress rate; record device, rate, duration, observations, frame evidence and limitations. A 60-second stress test is suggested, not a substitute for review. Widget tests should use fake feeds and bounded pumps rather than pumpAndSettle with a perpetual timer.

Unit/data/BLoC/widget/integration coverage must include all checklist requirements, including deterministic price changes, independent symbol rebuild behavior where feasible, multiple watchlists, persistence cold restart, duplicate submission, stale price validation, rollback, sort rank crossing, exact row/aggregate reconciliation and all-ten-stocks stress. Keep test assertions meaningful. Add a test-only controllable market source via DI; no hardcoded trade success or hidden production shortcuts.

## 10. Documentation, Git and submission

README.md: overview, feature screenshots if actually captured, prerequisites (Flutter stable, supported mobile target), exact run commands, test commands, architecture and data flow, folder structure, package rationale, tick-rate toggle, mock data and assumptions, paise/weighted average/transaction explanation, persistence and lifecycle, performance methodology/results or unverified items, known limitations, and walkthrough link placeholder until user supplies real video. Do not include private applicant data or original email/PDF in public repo. Use proper .gitignore. Keep meaningful incremental Git commits if permitted by the user/workspace; never fabricate history, auto-push, publish or overwrite user changes. Suggested commits: scaffold; market feed; watchlists; trade execution; holdings; tests/docs. Report actual Git status and commands executed. User will create/publish public GitHub repo and record short walkthrough video (Loom or screen recording) demonstrating all four features, then attach it to submission.

Create `VERIFICATION_REPORT.md` mapping checklist IDs to PASS / FAIL / NOT RUN, evidence (test name, command output, manual device check), and fixes/limitations. Only mark checklist boxes after real verification; distinguish source inspection, automated tests, actual app/device checks and manual submission tasks. At completion give summary of implemented files/features, architecture choices, tests and actual results, remaining issues and next manual steps. Prioritize all mandatory behavior over extra features. Start implementation now and continue phase by phase.
