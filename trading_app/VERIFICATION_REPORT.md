# Verification report

Date: 8 December 2026. Host: Windows 10.0.26300. Flutter 3.50.2 stable (revision 7ba05ddf9b, 2026-12-04), Dart 3.14.2, DevTools 2.61.0.

This pass re-read the assignment prompt, the checklist, and the feature source. Status is only PASS, FAIL, or NOT RUN. A file existing is not treated as a passing test. No profile-mode frame times were measured, and none are invented below.

## Commands run in this pass

All commands were run from `trading_app/`.

| Command | Result |
| --- | --- |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | 87 files, 0 changes, exit 0 |
| `flutter analyze` | No issues found (12.6s) |
| `flutter test` | 35 tests passed, exit 0 |
| `flutter test integration_test -d windows` | 1 test passed. Built `build/windows/x64/runner/Debug/trading_app.exe` (16.7s) and launched it |
| `flutter build apk --debug` | Built `build/app/outputs/flutter-apk/app-debug.apk` (Gradle `assembleDebug` 38.0s, exit 0) |
| `flutter devices` | RMX2151 `X4KJ4XB6V8BQQSGY`, Android 12 (API 31), plus Windows, Chrome, and Edge |
| `flutter install --debug -d X4KJ4XB6V8BQQSGY` | Installed `app-debug.apk` in 8.3s. A first `flutter install` without `--debug` uninstalled the previous app while looking for a missing release APK, so this launch uses a fresh database |

`flutter test` is the runner total: `test/widget_test.dart`, `test/unit`, `test/data`, `test/bloc`, and `test/widget`.

## Earlier device session, same day

`flutter run -d X4KJ4XB6V8BQQSGY` installed and launched a debug APK on a Realme RMX2151 (Android 12, API 31). The session later printed "Lost connection to device" and exited 0. That binary's `app-debug.apk` timestamp was 20:24. The bloc files were split at 21:17, so that phone process was not this pass's APK. This pass rebuilt the APK and did not install it, because the phone was unplugged.

What that session actually showed:

- Watchlist: "No watchlists", Create watchlist, the simulated banner, and the four navigation labels. The on-device database had no watchlist rows, so this was the post-delete state, not a missing seed.
- Market: Normal selected, tick count 613, and live rows including RELIANCE ₹1,447.73 −₹2.77 −0.19% and TCS ₹3,476.82 +₹26.57 +0.77%. AXISBANK was below the fold. Gain and loss colors were visible.
- Holdings: Invested, Current, and P&L ₹0.00, P&L % "—", sort "P&L high to low", "No holdings".
- Orders, newest first: Sell ICICIBANK ₹2,500.04 (2 @ ₹1,250.02, cash ₹99,992.54) then Buy ICICIBANK ₹2,507.50 (2 @ ₹1,253.75, cash ₹97,492.50). The pulled database cash was 9,999,254 paise. 250750 − 250004 = 746, and 10,000,000 − 746 = 9,999,254.
- Debug startup logged skipped frames (174, then 32, then 12). That is not a profile timeline and is not used as a performance pass.

## Review result

No production defect was confirmed. `lib/` was not changed. Tests that were weaker than the checklist were tightened and re-run:

- `persistence_test` now renames "ideas" to "notes", rejects a blank rename and a blank create, rejects a case-insensitive clash with "My Watchlist", and reads "notes" back after a cold reopen.
- The ticket widget test now reads available cash (10,000,000 paise), held quantity 0, and projected value `3 ×` the updated INFY price after the tick.
- The holdings widget test pumps a second frame after the ITC tick, expects the ITC row build count to rise, expects the TCS row build count to stay put, and reads quantity, average, LTP, value, P&L, and P&L % for both rows.

The first holdings assertion failed when it ran before that second frame (`LTP ₹800.00` was absent). The second pump showed the updated row. That was test timing, not a stuck price.

## Checklist

| ID | Status | Evidence |
| --- | --- | --- |
| A01 | PASS | `flutter pub get` had already resolved the lockfile. This pass: `flutter analyze` on Flutter 3.50.2 / Dart 3.14.2. Null safety is the language default. |
| A02 | PASS | `flutter install --debug -d X4KJ4XB6V8BQQSGY` installed the current debug APK and `am start` opened it on the RMX2151 with no API keys. |
| A03 | PASS | Feature folders split domain, data, and presentation. Domain files do not import Flutter, BLoC, sqflite, or GetIt. Blocs handle events. Pages call repositories and domain services. GetIt appears in `lib/app/di/injection.dart` and `lib/app/app.dart` only. |
| A04 | PASS | `configureDependencies` is the composition root. One `MockMarketRepository` and one `AccountRepositoryImpl` are registered. Holdings and Orders subscribe to those repositories. Ticket blocs are created per route and closed with the route. |
| A05 | PASS | No `TODO` left in `lib`. Failures are `AppFailure`. `getIt.reset` disposes the database, feed, repositories, and blocs. Each bloc cancels its subscription in `close`. |
| A06 | PASS | `market_feed_test` and `market_page_test` expect the ten assignment symbols. |
| A07 | PASS | `persistence_test` expects 10,000,000 paise and "My Watchlist" from `onCreate` only. The banner string is asserted in widget and integration tests. |
| W01 | PASS | `persistence_test` creates "ideas", and that list becomes active. |
| W02 | PASS | That test renames the active list to "notes", rejects "my watchlist" and a blank name, deletes the default list, deletes the last list in a separate test, and reads "notes" back after `AppDatabase.open` on the same file. |
| W03 | NOT RUN | `_StockPicker` lists `StockUniverse.symbols` and disables symbols already on the list. `addSymbol` also rejects a duplicate. No test opens the sheet. |
| W04 | PASS | The persistence test stores TCS on the default list and on the created list. Rows select `quoteFor(symbol)` from the one snapshot. A widget with both lists on screen was not compared. |
| W05 | PASS | The same test reorders index 0 to 2 and then 2 to 0, then reads that order after a cold reopen. `watchlist_page.dart` passes `onReorderItem` indexes through, which matches the repository's remove-then-insert. A pointer drag was not pumped. |
| W06 | NOT RUN | Rows use `ValueKey(symbol)` and a per-symbol `BlocSelector`. No test reorders and then ticks. |
| W07 | PASS | Removing RELIANCE is still absent after reopen. Market rows keep their own selectors. |
| W08 | PASS | Watchlist rows use `QuoteFlashRow`. `market_page_test` asserts symbol, LTP, change, and change % keys, then a tick. |
| W09 | NOT RUN | `onTap` pushes `/ticket/$symbol`. No test taps a watchlist row. |
| W10 | PASS | The earlier RMX2151 session showed "No watchlists" after the lists had been deleted. This pass, after a fresh install, showed the seeded "My Watchlist" chip, "My Watchlist is empty", and "Add one of the ten stocks." |
| W11 | PASS | Cold reopen restores the renamed list and does not resurrect the deleted default list or the wallet. |
| W12 | PASS | Create trims "  ideas  ". "IDEAS", a blank create, and a blank rename are `Err`. `account_repository_test` keeps the previous board when the watchlist write fails. The repository mutex is `sequential()` on the bloc as well. |
| M01 | PASS | `market_page_test` finds all ten symbols and the LTP, change, and change % keys, plus the banner. The phone showed the same screen with a live tick count. |
| M02 | PASS | `market_feed_test` checks the seed, a positive bounded walk, and one repository stream. |
| M03 | PASS | That test uses `fakeAsync`. One second of normal time reaches revision 10. The next second of stress reaches revision 60, which is 50 ticks in that second and six ticks per symbol. This is fake-async time, not a device stopwatch. |
| M04 | PASS | `market_page_test` expects `flash-RELIANCE-up`, then no flash on an identical price, then `flash-RELIANCE-down` while the session change stays `+₹0.30`. |
| M05 | PASS | That test's `BuildTracker` count rises only for RELIANCE. The stress chip does not increase row counts. |
| M06 | NOT RUN | No profile-mode scroll. The debug phone log's skipped frames are startup jank, not this measurement. |
| M07 | NOT RUN | The integration test opens Market and finds every symbol. It does not leave and compare a revision. The phone changed tabs, and no before/after LTP was recorded. |
| M08 | NOT RUN | No test holds Market, Watchlist, Holdings, and the ticket on one revision. |
| M09 | PASS | `market_feed_test` toggles the rate 20 times and expects one timer. Dispose stops ticks. The widget and integration tests tap Stress and Normal with no exception. |
| M10 | PASS | The mock repository does not touch SQLite. Feed tests cover order, cadence, the initial snapshot, and up/down/flat ticks. |
| T01 | NOT RUN | Tests construct `TicketPage` directly. Watchlist, market, and holdings taps were not driven. |
| T02 | PASS | The ticket widget test reads the quantity field, inline error, live LTP, `projected-value` for 3 shares, `available-cash` at 10,000,000 paise, and `held-quantity` 0. `ticket_bloc_test` changes Buy to Sell without clearing quantity. |
| T03 | PASS | That widget test enters "3", moves INFY by 25 paise, and still reads "3", the new LTP, and `3 ×` the new price. |
| T04 | PASS | `money_and_trades_test` rejects blank, zero, fractional, and oversized quantities. The ticket bloc test rejects a fractional quantity with no order. The field also filters to digits. |
| T05 | PASS | The money test covers an exact-balance buy and an insufficient-cash buy. |
| T06 | PASS | The money test rejects an oversell. A full sell of the remaining quantity is covered with the cost-basis case. |
| T07 | PASS | `persistence_test` bumps ITC during `commitTrade` and stores the price captured before the bump (42010, total 84020). |
| T08 | PASS | The worked example buys 3 then 2 and expects quantity 5 and cost 52070 paise. |
| T09 | PASS | Selling 2 of those 5 leaves quantity 3 and cost 31242 paise, and credits 24060 paise. |
| T10 | PASS | The full-sell case removes the holding and clears its cost. |
| T11 | PASS | `ticket_bloc_test` raises the live price after a preview and expects rejection with no receipt. |
| T12 | PASS | `ticket_and_holdings_test` shows the LT receipt price after a later LT tick and does not show the new price. |
| T13 | PASS | Two concurrent 600-share ITC buys: one success, one insufficient cash, quantity 600. The ticket bloc ignores a second submit. |
| T14 | PASS | `persistence_test` aborts `applyTrade` and expects the wallet, holding, and order to roll back. |
| T15 | PASS | The captured-fill test reopens the same database file and reads the cash, holding, and order. The phone database still had the two ICICIBANK orders and cash 9,999,254 after a later launch. |
| T16 | PASS | An insufficient-cash buy is not present in `orders`. History is loaded `ORDER BY seq DESC`. The phone list was newest first. |
| H01 | PASS | `holdings_projector_test` expects invested, current, and P&L of 0 and a null percent for an empty book. The phone showed ₹0.00 and "—". |
| H02 | PASS | After an ITC tick to 80000 paise, the holdings widget test reads Qty 1, Avg, LTP, Value, P&L, and P&L % for ITC (`+60.00%`) and TCS (`0.00%`). |
| H03 | PASS | That test buys ITC and TCS through the repository and then finds both rows. |
| H04 | PASS | The ITC tick increases `holding-ITC` builds and does not increase `holding-TCS` builds. The second `pump` is required before the new text is in the tree. |
| H05 | PASS | Default sort is P&L high to low. The widget test selects Symbol A to Z and expects ITC then TCS. `holdings_projector_test` expects value-descending with an ITC-before-TCS tie break. |
| H06 | PASS | The projector test crosses P&L ranks. The bloc test keeps the untouched row instance when the other symbol changes rank. |
| H07 | PASS | HDFCBANK +5000 paise and INFY −10000 paise produce invested 40000, current 35000, P&L −5000, hundredths −1250. Cash is not in the denominator. |
| H08 | NOT RUN | `onTap` pushes `/ticket/${row.symbol}`. No test taps a holding. |
| H09 | PASS | Account reopen restores the holding. Live fields are projected from the current quote, which is not stored. |
| H10 | NOT RUN | No device scroll of ten holdings under stress. |
| F01 | PASS | Money tests reject an overflowing product. Authoritative amounts in `lib` are integers. The only `double` in `lib` is `ThemeExtension.lerp`. |
| F02 | PASS | Worked buy example in `money_and_trades_test`. |
| F03 | PASS | Mark-to-market assertions in that test: 60150, 8080, and 1552 hundredths. |
| F04 | PASS | Partial-sell cash assertion: 9971990 paise. |
| F05 | PASS | Cost stays 40005 paise. A one-share sell allocates 10001 and leaves 30004. The full sell clears the row. |
| F06 | PASS | The projector formats a zero book without dividing by zero. Signed format tests cover gain and loss. The phone empty book showed "—". |
| F07 | PASS | The two-holding aggregate above. |
| F08 | PASS | `formatInrPaise` grouping and sign tests, including the `+₹0.30` widget assertion. |
| F09 | PASS | Watchlist replace and `commitTrade` run in SQL transactions. The aborted `applyTrade` test uses a real temporary SQLite file. |
| F10 | PASS | Watchlist storage failure leaves memory unchanged. Concurrent buys cannot overspend. Bootstrap keeps the file and offers retry. The retry button itself was not pumped. |
| U01 | PASS | The RMX2151 screens showed the banner, bottom navigation, signed market moves in gain and loss colors, and readable order amounts. TalkBack was not used. A populated holdings list was not on that device. |
| U02 | PASS | The ticket test uses a 320×700 surface and text scale 1.4, then `takeException()` is null. |
| U03 | NOT RUN | Integration startup reaches the shell, and the phone showed empty watchlist and holdings states. The database-open retry screen was not pumped. |
| U04 | NOT RUN | No profile run and no frame timeline. |
| U05 | PASS | Market and holdings widget tests count builds per symbol. |
| U06 | PASS | `market_feed_test` pauses and resumes without a second timer. `MarketLifecycleBinder` calls `pause` on `paused` and `hidden`, and `resume` on `resumed`. The phone was not backgrounded for this check. |
| U07 | PASS | This report records the fake-async tick counts and states that phone frame times were not measured. |
| Q01 | PASS | Format command exited 0 on 87 files. |
| Q02 | PASS | `flutter analyze`: No issues found. |
| Q03 | PASS | `flutter test`: 35 passed. |
| Q04 | PASS | `flutter test integration_test -d windows`: 1 passed. |
| Q05 | PASS | `flutter build apk --debug` succeeded, then `flutter install --debug -d X4KJ4XB6V8BQQSGY` installed that APK. The app opened on Watchlist, Market, Holdings, and Orders. Market showed all ten symbols, Normal mode, and the tick count moved from 359 to 524. |
| Q06 | PASS | This file. |
| S01 | PASS | `trading_app/README.md` has the prerequisites and `flutter pub get` / `flutter run`. |
| S02 | PASS | That README covers architecture, the tick path, paise, the transaction, the debug phone session, and the missing profile measurement. |
| S03 | NOT RUN | No git commit was created. |
| S04 | NOT RUN | No public GitHub push was verified. |
| S05 | NOT RUN | No walkthrough video. |
| S06 | NOT RUN | Submission is the applicant's step. Deadline on the checklist: Friday 11 December 2026. |

## Fixes in this pass

- No application source defect was confirmed, so `lib/` was left unchanged.
- Watchlist rename, blank names, and the cold reopen of the renamed list are now executed in `test/data/persistence_test.dart`.
- The ticket widget test now checks cash, shares held, and the projected value after a tick.
- The holdings widget test now waits for the frame that paints the new ITC price and checks every row column, while still requiring the TCS row not to rebuild.

## Remaining issues

- The stock picker, watchlist and holdings navigation into the ticket, the empty-membership watchlist, and the database-open retry button are implemented and were not driven.
- Drag-reorder of a live row was not pumped. The index math and its persistence were.
- Stress throughput is `fakeAsync`, not a wall clock. Profile mode was not run.
- Installing without `--debug` uninstalled the previous app before failing, so the ICICIBANK orders from the earlier phone session are gone. The fresh database seeded My Watchlist and ₹1,00,000.
- Git history, a public repository, and the walkthrough video are still the applicant's steps.

## Submission readiness

The app is ready for a manual review of the code and the tests. `flutter analyze`, `flutter test`, the Windows integration test, and `flutter build apk --debug` passed, and that debug APK was installed and opened on the RMX2151. It is not a finished submission: the profile items (M06, H10, U04) and S03–S06 were not done.
