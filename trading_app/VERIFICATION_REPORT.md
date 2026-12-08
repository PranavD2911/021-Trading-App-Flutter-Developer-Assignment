# Verification report

Date: 8 December 2026. Host: Windows 10.0.26300. Flutter 3.50.2 stable, Dart 3.14.2. No Android phone or emulator was connected. Connected devices: `windows`, `chrome`, `edge`.

Commands that were run from `trading_app/`:

| Command | Result |
| --- | --- |
| `flutter pub get` | Dependencies resolved |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | 77 files, 0 changes, exit 0 |
| `flutter analyze` | No issues found |
| `flutter test` | 35 tests passed |
| `flutter test integration_test -d windows` | 1 test passed. Built `build/windows/x64/runner/Debug/trading_app.exe` and launched it |
| `flutter build apk --debug` | Built `build/app/outputs/flutter-apk/app-debug.apk` (Gradle 453.8s, exit 0) |
| `flutter run -d windows` | Launched `lib/main.dart` in debug mode, built the Windows executable, and printed the Flutter run key commands. The session was then stopped. |

`flutter test` count is the runner total, not an estimate. It includes `test/widget_test.dart`, `test/unit`, `test/data`, `test/bloc`, and `test/widget`.

Profile mode, a frame timeline, and an installed Android session were not run. Those items stay unchecked.

## Checklist

| ID | Status | Evidence |
| --- | --- | --- |
| A01 | PASS | `flutter pub get` and `flutter analyze` on Flutter 3.50.2 / Dart 3.14.2. Null safety is the language default. |
| A02 | NOT RUN | No mobile device. Windows launch is recorded under Q04. The checklist wording asks for a mobile target. |
| A03 | PASS | Feature folders split domain, data, and presentation. Domain files do not import Flutter. Blocs handle events. Pages delegate rules to repositories and domain services. |
| A04 | PASS | `configureDependencies` is the only GetIt composition root. One `MockMarketRepository` and one `AccountRepositoryImpl` are registered. Holdings and Orders subscribe to repositories, not to other blocs. |
| A05 | PASS | No `TODO` or placeholder left in `lib`. Failures are the sealed `AppFailure` type. Blocs, repositories, and the database are closed from the composition root. |
| A06 | PASS | `market_feed_test` and `market_page_test` expect exactly the ten assignment symbols. |
| A07 | PASS | `persistence_test` expects 10,000,000 paise and "My Watchlist" only from `onCreate`. The banner string is asserted in widget and integration tests. |
| W01 | PASS | `persistence_test` creates "ideas", and that list becomes the active list. |
| W02 | PARTIAL | Delete of the active list and of the last list is in `persistence_test`. Rename is implemented and was not called by a test. |
| W03 | NOT RUN | The picker is implemented for the ten symbols. No widget test opens it. |
| W04 | PASS | The same persistence test stores TCS on the default list and on "ideas". |
| W05 | PASS | That test reorders index 0 to 2 and then 2 to 0, closes the database, and reads the order back. |
| W06 | NOT RUN | Live watchlist rows were not instrumented. The shared quote row is covered on the market page. |
| W07 | PASS | Removing RELIANCE is still absent after `AppDatabase.open` on the same file. |
| W08 | PASS | Watchlist rows use `QuoteFlashRow`. `market_page_test` asserts symbol, LTP, change, and change % keys, then a tick. |
| W09 | NOT RUN | Navigation from a watchlist row to `/ticket/:symbol` was not tapped in a test. |
| W10 | NOT RUN | Empty-list and no-list widgets exist. They were not pumped. |
| W11 | PASS | Cold reopen in `persistence_test` restores one renamed-by-create list and does not resurrect the deleted default list or the wallet. |
| W12 | PASS | Create trims "  ideas  ". "IDEAS" is rejected. `account_repository_test` keeps the previous board when the watchlist write fails. |
| M01 | PASS | `market_page_test` finds all ten symbols and the LTP, change, and change % keys, plus the simulated banner. |
| M02 | PASS | `market_feed_test` checks the seed, a positive bounded walk, and one repository stream. |
| M03 | PASS | The same test uses `fakeAsync`. One second of normal time reaches revision 10 (one tick per symbol). The next second of stress reaches revision 60 (six ticks per symbol, 50 ticks in that second). This is fake-async time, not a device stopwatch. |
| M04 | PASS | `market_page_test` expects `flash-RELIANCE-up`, then no flash on an identical price, then `flash-RELIANCE-down` while the session change stays `+₹0.30`. |
| M05 | PASS | That test records `BuildTracker` counts. A RELIANCE tick increases only the RELIANCE count. The stress chip does not increase row counts. |
| M06 | NOT RUN | No profile-mode scroll on a device. |
| M07 | PARTIAL | The integration test opens Market from the shell and finds every symbol. It does not leave and return to compare a revision. |
| M08 | NOT RUN | No single test holds Market, Watchlist, Holdings, and the ticket on one revision. |
| M09 | PASS | `market_feed_test` toggles the rate 20 times and expects one timer. Dispose stops ticks. The widget and integration tests tap Stress and Normal with no exception. |
| M10 | PASS | The mock repository does not touch SQLite. Feed tests cover order, cadence, the initial snapshot, and up/down/flat ticks. |
| T01 | NOT RUN | The ticket route exists. Tests construct `TicketPage` directly. |
| T02 | PARTIAL | The ticket widget test shows the quantity field, inline error, and live LTP. Cash, holdings, and projected value are built by that page and were not separate assertions. |
| T03 | PASS | That test enters "3", moves INFY by 25 paise, and still reads "3" plus the new LTP. |
| T04 | PASS | `money_and_trades_test` rejects blank, zero, fractional, and oversized quantities. The ticket bloc test rejects a fractional quantity with no order. |
| T05 | PASS | The money test covers an exact-balance buy and an insufficient-cash buy. |
| T06 | PASS | The money test rejects an oversell. A full sell of the remaining quantity is covered with the cost-basis case. |
| T07 | PASS | `persistence_test` bumps ITC during `commitTrade` and stores the price captured before the bump. |
| T08 | PASS | The worked example buys 3 then 2 and expects quantity 5 and cost 52070 paise. |
| T09 | PASS | Selling 2 of those 5 leaves quantity 3 and cost 31242 paise, and credits 24060 paise. |
| T10 | PASS | The full-sell case removes the holding and clears its cost. |
| T11 | PASS | `ticket_bloc_test` raises the live price after a preview and expects rejection with no receipt. |
| T12 | PASS | `ticket_and_holdings_test` shows the LT receipt price after a later LT tick and does not show the new price. |
| T13 | PASS | Two concurrent 600-share ITC buys: one success, one insufficient cash, quantity 600. The ticket bloc ignores a second submit. |
| T14 | PASS | `persistence_test` aborts `applyTrade` and expects the wallet, holding, and order to roll back. |
| T15 | PASS | The captured-fill test reopens the same database file and reads the cash, holding, and order. |
| T16 | PASS | An insufficient-cash buy is not present in `orders`. History is loaded newest first from `seq`. |
| H01 | PASS | `holdings_projector_test` expects invested, current, and P&L of 0 and a null percent for an empty book. |
| H02 | NOT RUN | The holdings page builds those columns. The widget test does not assert each label. |
| H03 | PASS | The holdings widget test buys ITC and TCS through the repository and then finds both rows. |
| H04 | PASS | An ITC tick in that test does not increase the `holding-TCS` build count. |
| H05 | PASS | Default sort is P&L high to low. The test selects Symbol A to Z and expects ITC then TCS. Value high to low is the third enum value. Ties break by symbol. |
| H06 | PASS | The projector test crosses P&L ranks. The bloc test keeps the untouched row instance when the other symbol changes rank. |
| H07 | PASS | HDFCBANK +5000 paise and INFY −10000 paise produce invested 40000, current 35000, P&L −5000, hundredths −1250. Cash is not in the denominator. |
| H08 | NOT RUN | Tapping a holding was not driven. |
| H09 | PASS | Account reopen restores the holding. Live fields are projected from the current quote, which is not stored. |
| H10 | NOT RUN | No device scroll of ten holdings under stress. |
| F01 | PASS | Money tests reject an overflowing product and never use `double` for the stored amounts. |
| F02 | PASS | Worked buy example in `money_and_trades_test`. |
| F03 | PASS | Mark-to-market assertions in that test: 60150, 8080, and 1552 hundredths. |
| F04 | PASS | Partial-sell cash assertion: 9971990 paise. |
| F05 | PASS | Cost stays 40005 paise. A one-share sell allocates 10001 and leaves 30004. The full sell clears the row. |
| F06 | PASS | The projector formats a zero book without dividing by zero. Signed format tests cover gain and loss. |
| F07 | PASS | The two-holding aggregate above. |
| F08 | PASS | `formatInrPaise` grouping and sign tests, including the `+₹0.30` widget assertion. |
| F09 | PASS | Watchlist replace and `commitTrade` run in SQL transactions. The aborted `applyTrade` test uses a real temporary SQLite file. |
| F10 | PASS | Watchlist storage failure leaves memory unchanged. Concurrent buys cannot overspend. Bootstrap keeps the file and offers retry. The retry button itself was not pumped. |
| U01 | NOT RUN | No visual accessibility pass beyond the widget surfaces above. |
| U02 | PASS | The ticket test uses a 320×700 surface and text scale 1.4, then `takeException()` is null. |
| U03 | PARTIAL | Integration startup reaches the shell. The database-error retry screen was not pumped. |
| U04 | NOT RUN | No profile run and no frame timeline. |
| U05 | PASS | Market and holdings widget tests count builds per symbol. |
| U06 | PASS | `market_feed_test` pauses and resumes without a second timer. The app observer pauses on `paused` and `hidden`. |
| U07 | PASS | This report records the fake-async tick counts and states that phone frame times were not measured. |
| Q01 | PASS | Format command exited 0. |
| Q02 | PASS | `flutter analyze`: No issues found. |
| Q03 | PASS | `flutter test`: 35 passed. |
| Q04 | PASS | `flutter test integration_test -d windows`: 1 passed. No phone was available, so the device id is `windows`. |
| Q05 | PARTIAL | `flutter build apk --debug` succeeded. The APK was not installed or launched. |
| Q06 | PASS | This file. |
| S01 | PASS | `trading_app/README.md` has the prerequisites and the two run commands. |
| S02 | PASS | That README covers architecture, the tick path, paise, the transaction, and the limits. |
| S03 | NOT RUN | No git commit was created in this session. |
| S04 | NOT RUN | No public GitHub push. |
| S05 | NOT RUN | No walkthrough video. |
| S06 | NOT RUN | Submission is the applicant's step. Deadline on the checklist: Friday 11 December 2026. |

## Remaining issues

- Rename, the stock picker, empty watchlist screens, ticket entry from a row, and the database-open retry button are implemented and not covered by a widget test.
- Stress throughput is measured with `fakeAsync`, not a wall clock on a phone.
- `flutter run` on Android was not executed because no device or emulator was connected.
