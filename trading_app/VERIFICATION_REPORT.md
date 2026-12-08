# Verification report

Date: 8 December 2026. Host: Windows 10.0.26300. Flutter 3.50.2 stable, Dart 3.14.2.

Status is only PASS, FAIL, or NOT RUN. A file existing is not a passing test. Widget-test and `fakeAsync` clocks are not device frame times. No profile timeline was recorded.

## Commands run in this pass

All commands were run from `trading_app/`.

| Command | Result |
| --- | --- |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | 92 files, 0 changed, exit 0 |
| `flutter analyze` | No issues found (7.6s), exit 0. An earlier run in this pass reported one unused import in `market_consistency_test.dart`; that import was removed before this clean run |
| `flutter test` | 43 tests passed, exit 0 (37.7s) |
| `flutter test integration_test -d windows` | 2 tests passed, exit 0 (102s). Built `build/windows/x64/runner/Debug/trading_app.exe` |
| `flutter build apk --debug` | Built `build/app/outputs/flutter-apk/app-debug.apk` (`assembleDebug` 59.5s), exit 0 |
| `flutter build apk --release` | Built `build/app/outputs/flutter-apk/app-release.apk` (53.4MB, `assembleRelease` 206.1s), exit 0. The build printed a font warning for `packages/cupertino_icons/CupertinoIcons`. The app source does not reference that icon font. Release signing still uses the debug keystore so the build can complete without a private key |
| `flutter install --debug` on the connected Android phone | Uninstalled the previous copy, then installed this pass's `app-debug.apk` in 11.0s, exit 0 |
| `am start` of `com.example.trading_app/.MainActivity` | The process was running afterward. The phone was on the lock screen, then disconnected. This pass did not see the app UI |

`flutter test` covers `test/unit`, `test/data`, `test/bloc`, and `test/widget`. The integration command ran `app_test.dart` and `trade_flow_test.dart`.

## Which APK was installed

This pass installed the debug APK produced by the `flutter build apk --debug` command above. That install removes the previous app data, so any earlier on-device orders are gone. The release APK was built and was not installed. An earlier same-day debug session, including a market tick counter moving on screen, was a different binary and is not evidence for this APK. No device serial is recorded here.

## Checklist

| ID | Status | Evidence |
| --- | --- | --- |
| A01 | PASS | This pass analyzed and tested the project on Flutter 3.50.2 / Dart 3.14.2. `pubspec.lock` is present. Null safety is the language default. |
| A02 | PASS | `flutter install --debug` installed this pass's debug APK and `am start` left the process running. No API key is required. The phone was locked, so the UI was not seen. |
| A03 | PASS | Feature folders split domain, data, and presentation. Domain files do not import Flutter, BLoC, sqflite, or GetIt. Pages send events. GetIt is limited to the composition root. |
| A04 | PASS | `configureDependencies` registers one market repository and one account repository. Ticket blocs are created per route. |
| A05 | PASS | Failures are `AppFailure`. Blocs cancel subscriptions in `close`. `cupertino_icons` was unused and is removed. No `print` calls in `lib`. |
| A06 | PASS | Feed and market widget tests expect the ten assignment symbols. The watchlist widget test scrolls the picker to every `pick-$symbol` key. |
| A07 | PASS | Persistence tests expect 10,000,000 paise and "My Watchlist" from `onCreate` only. The banner is asserted in widget and integration tests. |
| W01 | PASS | `watchlist_flow_test` creates "Ideas" through the dialog and switches back with `watchlist-chip-$defaultWatchlistId`. Persistence tests also create a second list. |
| W02 | PASS | `persistence_test` renames the active list, rejects a blank rename and a case-insensitive clash, and deletes lists including the last one. |
| W03 | PASS | The watchlist widget test scrolls all ten picker rows, adds RELIANCE, reopens the sheet, finds that row's `onTap` is null, and adds TCS. |
| W04 | PASS | The persistence test stores one symbol on two lists. Rows read `quoteFor(symbol)` from the shared snapshot. |
| W05 | PASS | The widget test drags `drag-RELIANCE` below TCS and reads `[TCS, RELIANCE]` from the bloc and the memory store. The persistence test reorders index 0 to 2 and 2 to 0, then reads that order after a cold reopen. |
| W06 | PASS | During that drag the test sets RELIANCE to 146000 paise and TCS to 346000 paise, and both the in-gesture rows and the reordered rows show those prices on the matching symbols. |
| W07 | PASS | The same widget test taps `remove-TCS` and the memory list is `[RELIANCE]`. The persistence test still finds a removed symbol absent after reopen. |
| W08 | PASS | Watchlist rows use `QuoteFlashRow`. Market widget tests assert symbol, LTP, change, and change %. |
| W09 | PASS | After the reorder, the widget test taps RELIANCE and finds `quantity-field` with the RELIANCE price ₹1,460.00. |
| W10 | PASS | That widget test starts from "My Watchlist is empty". This pass did not see that screen on the phone. |
| W11 | PASS | Cold reopen in `persistence_test` restores the renamed list and does not resurrect a deleted list or reset the wallet. |
| W12 | PASS | Blank and case-clashing names are `Err`. A failed watchlist write leaves the previous board. Mutations use `sequential()`. |
| M01 | PASS | `market_page_test` finds all ten symbols and the price keys. The Windows integration test finds every symbol on Market. |
| M02 | PASS | `market_feed_test` checks the seed, a positive bounded walk, and one repository stream. |
| M03 | PASS | In `fakeAsync`, one normal second reaches revision 10, the next stress second reaches revision 60 (50 ticks, six per symbol), and the next extreme second reaches revision 160 (100 ticks, sixteen per symbol). This is not a device stopwatch. |
| M04 | PASS | `market_page_test` expects a green flash, no flash on an identical price, then a red flash while the session change stays positive. |
| M05 | PASS | That test's build count rises only for the ticked symbol. `stress_rebuild_test` pumps 50 separate 20 ms frames and expects each holding row to build once per its own ticks. |
| M06 | NOT RUN | No profile-mode scroll on a device. |
| M07 | PASS | `market_consistency_test` sets RELIANCE to 148000 paise while Market is not the visible branch, calls `router.go('/market')`, and every visible and offstage RELIANCE price is ₹1,480.00. ₹1,470.00 is absent. |
| M08 | PASS | The same test reads ₹1,465.00 on the watchlist and, after opening Market, on both the visible and offstage rows. Holdings shows `LTP ₹1,470.00` after the next tick. The ticket's `ticket-ltp` matches, and `market.current.revision` equals `holdingsBloc.state.marketRevision`. |
| M09 | PASS | The feed test cycles normal, stress, and extreme 20 times, then expects one running timer and a 10-tick stress interval over 200 ms. Pause stops the revision. The lifecycle widget test pauses on `paused`, resumes one tick, and stops again on `hidden`. |
| M10 | PASS | The mock repository does not touch SQLite. Feed tests cover order, cadence, the initial snapshot, and direction. |
| T01 | PASS | The watchlist widget test opens the RELIANCE ticket from the row. `trade_flow_test` opens the RELIANCE ticket from `holding-row-RELIANCE` and sells. |
| T02 | PASS | The ticket widget test reads the quantity field, live LTP, projected value, available cash at 10,000,000 paise, and held quantity 0. |
| T03 | PASS | That test enters "3", moves INFY, and still reads "3" with the new projected value. |
| T04 | PASS | The quantity widget test enters `-5`, `1.5`, `0`, `abc`, and `12a`. The field keeps each string, shows the parser error, leaves `submit-order` disabled, and places no order. Entering `5` enables submit. The integration test enters `1.5` on the live ticket and also leaves submit disabled. |
| T05 | PASS | The money test covers an exact-balance buy and an insufficient-cash buy. The integration test enters 69 RELIANCE shares, shows "Not enough cash for this order", and the cash line stays at the seeded balance. |
| T06 | PASS | The money test rejects an oversell. A full sell of the remaining quantity is covered with the cost-basis case. |
| T07 | PASS | `persistence_test` bumps ITC during `commitTrade` and stores the price captured before the bump. |
| T08 | PASS | The worked example buys 3 then 2 and expects quantity 5 and cost 52070 paise. |
| T09 | PASS | `trade_flow_test` buys 5 RELIANCE at the frozen ₹1,450.50 close, sells 2, and reads invested ₹4,351.50 and Qty 3. The money test covers the same allocation. |
| T10 | PASS | That integration test then sells the remaining 3. Cash returns to ₹1,00,000.00, the holdings page says "No holdings", and invested is ₹0.00. |
| T11 | PASS | `ticket_bloc_test` raises the live price after a preview and expects rejection with no receipt. |
| T12 | PASS | The ticket widget test shows the LT receipt price after a later LT tick and does not show the new price. |
| T13 | PASS | Two concurrent 600-share ITC buys: one success, one insufficient cash, quantity 600. The ticket bloc ignores a second submit. |
| T14 | PASS | `persistence_test` aborts `applyTrade` and expects the wallet, holding, and order to roll back. |
| T15 | PASS | The captured-fill test reopens the same database file and reads the cash, holding, and order. |
| T16 | PASS | The integration test's order list, after the rejected 69-share buy, has two "Sell RELIANCE" rows and one "Buy RELIANCE" row inside `OrdersPage`. An insufficient-cash buy is not stored. |
| H01 | PASS | `holdings_projector_test` expects zero totals and a null percent for an empty book. The integration test shows "No holdings" and invested ₹0.00 after the full sell. |
| H02 | PASS | The holdings widget test reads quantity, average, LTP, value, P&L, and P&L % after a tick. |
| H03 | PASS | The integration test shows Qty 5 after the buy, Qty 3 after the partial sell, and no row after the full sell. |
| H04 | PASS | An isolated ITC tick increases that row's build count and leaves the TCS count unchanged. |
| H05 | PASS | Default sort is P&L high to low. The widget test selects Symbol A to Z. The projector test covers value-descending. |
| H06 | PASS | The projector test crosses P&L ranks. The bloc test keeps the untouched row instance. The stress test keeps `holding-$symbol` keys across 50 ticks. |
| H07 | PASS | HDFCBANK +5000 paise and INFY −10000 paise produce invested 40000, current 35000, P&L −5000, hundredths −1250. Cash is not in the denominator. |
| H08 | PASS | `trade_flow_test` taps `holding-row-RELIANCE` and the Sell segment, then fills a sell. `market_consistency_test` opens the same row and reads `ticket-ltp`. |
| H09 | PASS | Account reopen restores the holding. Live fields are projected from the current quote. |
| H10 | NOT RUN | No device scroll of ten holdings under stress. The 50-tick widget test counts builds on the test clock. |
| F01 | PASS | Money tests reject an overflowing product. Authoritative amounts in `lib` are integers. |
| F02 | PASS | Worked buy example in `money_and_trades_test`. |
| F03 | PASS | Mark-to-market assertions: 60150, 8080, and 1552 hundredths. |
| F04 | PASS | Partial-sell cash assertion: 9971990 paise. |
| F05 | PASS | Cost stays 40005 paise. A one-share sell allocates 10001 and leaves 30004. The full sell clears the row. |
| F06 | PASS | The projector formats a zero book without dividing by zero. Signed format tests cover gain and loss. |
| F07 | PASS | The two-holding aggregate above. |
| F08 | PASS | `formatInrPaise` grouping and sign tests, including the `+₹0.30` widget assertion. |
| F09 | PASS | Watchlist replace and `commitTrade` run in SQL transactions. The aborted `applyTrade` test uses a real temporary SQLite file. |
| F10 | PASS | Watchlist storage failure leaves memory unchanged. Concurrent buys cannot overspend. Bootstrap keeps the file and offers retry. The retry button itself was not pumped. |
| U01 | PASS | Widget tests read aligned money text, signed change, and the four navigation labels. This pass did not inspect contrast on the phone. |
| U02 | PASS | The ticket test uses a 320×700 surface and text scale 1.4, then `takeException()` is null. |
| U03 | NOT RUN | Empty watchlist, holdings, and orders states are covered. The database-open retry screen was not pumped, and rapid navigation was not driven on a device. |
| U04 | NOT RUN | `flutter run --profile` was not run. No DevTools frame timeline was saved. |
| U05 | PASS | Market, holdings, and stress widget tests count builds per symbol. The market stress test expects the page build count to stay put while rows build. |
| U06 | PASS | The lifecycle widget test pauses and resumes one `MockMarketRepository` timer. A closed `TicketBloc` keeps its last INFY quote after a later tick. Leaving and returning to Market shows the new price. |
| U07 | PASS | This report separates the `fakeAsync` cadence from device frame time and marks the profile items NOT RUN. |
| Q01 | PASS | Format command exited 0 on 92 files. |
| Q02 | PASS | `flutter analyze`: No issues found. |
| Q03 | PASS | `flutter test`: 43 passed. |
| Q04 | PASS | `flutter test integration_test -d windows`: 2 passed. |
| Q05 | NOT RUN | The debug APK built and was installed, and the process started. The phone was on the lock screen and then disconnected, so the UI smoke of this binary was not done. |
| Q06 | PASS | This file. |
| S01 | PASS | `trading_app/README.md` has the prerequisites and `flutter pub get` / `flutter run`. |
| S02 | PASS | That README covers architecture, the tick path, paise, the transaction, Normal/Stress/Extreme, the debug/profile diagnostics panel, and the profile procedure. |
| S03 | NOT RUN | No git commit was created in this pass. |
| S04 | NOT RUN | No public GitHub push was verified. |
| S05 | NOT RUN | No walkthrough video. |
| S06 | NOT RUN | Submission is the applicant's step. Deadline on the checklist: Friday 11 December 2026. |

## Bugs found and fixed

- The quantity field used `FilteringTextInputFormatter.digitsOnly`, which rewrote `-5` to `5` and `1.5` to `15` before validation. The formatter is removed. The parser rejects the original text, the error stays under the field, and submit stays disabled.
- A long press on a watchlist row did not reorder it, because the row's tap target consumed the gesture. Each row now has a drag handle (`ReorderableDragStartListener`) and the list does not add a second default handle. The widget test drags that handle while prices change and checks the symbol order afterward.

## What was added without changing the trading rules

- Extreme mode uses the same single timer at 10 ms (100 ticks per second combined). It is covered in `fakeAsync` only.
- Debug and profile builds attach `SessionProbe` and a Market panel for wall-clock ticks per second, per-symbol tick counts, UI and raster averages and maxima, janky frames (over 16.667 ms), and rebuild count. Release builds omit it. No device reading from that panel was taken.
- `BootstrapApp` accepts an optional start hook so the integration test can inject a frozen feed and a temporary database. Production `main` still calls `configureDependencies()` with no arguments.
- `material_ui` stays. Flutter 3.50 deprecates `package:flutter/material.dart`.

## Remaining manual steps

- Unlock the phone and walk the installed debug APK: empty My Watchlist, live Market, empty Holdings, empty Orders. The install wiped the previous database.
- Run `flutter run --profile -d <device-id>`, open the DevTools URL, and record Performance while scrolling Market and Holdings in Normal, Stress, and Extreme. Read the on-screen panel's wall-clock ticks per second there. Do not copy the `fakeAsync` revision counts into that note.
- The database-open retry button is still untested.
- Git history, a public repository, and the walkthrough video remain submission steps.

## Submission readiness

Analyze, the 43 unit and widget tests, both Windows integration tests, and both APK builds passed. The debug APK from this pass is the one that was installed. The app is ready for a code review. It is not a finished submission: the locked phone blocked the UI smoke, profile items M06, H10, and U04 were not run, and S03–S06 are still open.
