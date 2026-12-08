# 021 Trading App — Acceptance Checklist

Deadline: Friday 11 December 2026. Source: 021 Trading App Flutter Developer Assignment, pages 1–4. All boxes start unchecked. Check only after verification; record evidence and failures in VERIFICATION_REPORT.md. A source inspection is not a device test. Items marked “engineering” or “submission enhancement” are recommended implementation/quality checks, not separately stated assignment requirements. Mobile target, initial wallet, sell-credit behavior and rounding are documented implementation choices.

## A. Project and architecture
- [x] A01 Flutter stable / null safety; dependencies resolve with `flutter pub get`.
- [ ] A02 `flutter run` launches on supported mobile target with no additional app setup; no backend/API keys.
- [x] A03 Feature-first domain/data/presentation boundaries and inward dependency rule; event-driven BLoC, no UI business logic. (engineering)
- [x] A04 Constructor DI; single market producer and single consistent account repository; no direct BLoC-to-BLoC dependency. (engineering)
- [x] A05 Immutable state, typed failures, disposal and clean readable code; no dead/placeholder implementation. (engineering)
- [x] A06 Exactly RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, AXISBANK available throughout app.
- [x] A07 Initial wallet seeded exactly once; simulated trading label; assumptions documented. (engineering)

## W. Feature 1 — Watchlist
- [x] W01 Create multiple watchlists and switch active watchlist.
- [ ] W02 Rename and delete lists, including currently active/last list; no crash.
- [ ] W03 Picker shows all 10 stocks; add a stock and prevent duplicates inside one list. (duplicate prevention is engineering)
- [x] W04 Same symbol can appear in multiple lists; shared LTP is identical for same tick/revision.
- [x] W05 Drag reorder works (including first-to-last and last-to-first); order persists after cold restart.
- [ ] W06 Reordered rows remain bound to correct symbols during live updates.
- [x] W07 Remove a stock; row no longer observes ticks in that list, absent after restart; other views still update.
- [x] W08 Each row displays symbol, LTP, signed change and change %; updates in place.
- [ ] W09 Watchlist tap opens ticket with correct symbol preselected.
- [ ] W10 Empty selected list and no-watchlists states are meaningful; user can add/create.
- [x] W11 Multiple lists, names, memberships and ordering restored after actual process restart (not hot reload); deleted lists stay deleted.
- [x] W12 Blank/whitespace names and duplicate-name policy handled, rapid edits serialized; storage failure shows recoverable error. (engineering)

## M. Feature 2 — Live Prices Mimic
- [x] M01 Market shows all 10 stocks with symbol, LTP, change, change %.
- [x] M02 Feed emits continuous realistic positive mock prices; one shared feed for all features.
- [x] M03 Normal rate is configurable; stress mode delivers >=5 ticks/sec per stock and >=50 total/sec, measured rather than assumed.
- [x] M04 Price increase flashes green, decrease red, based on previous LTP; identical price does not flash. Session change sign independent of flash direction.
- [x] M05 Only affected price cells/rows rebuild or visibly change on isolated symbol tick, verified with instrumentation/widget test.
- [ ] M06 Scrolling remains smooth as ticks arrive; normal and stress modes verified on device in profile mode.
- [ ] M07 Navigate away, return and verify current LTP; no stale snapshot.
- [ ] M08 Same symbol values consistent across Market, Watchlist, Holdings and ticket at same source revision.
- [x] M09 Stress toggle repeatedly; no duplicate timers, uncontrolled subscriptions, leaks or exceptions; cancel on teardown. (engineering)
- [x] M10 No database fetch/write on ticks; deterministic fake feed tests verify ordering, rate, initial/latest snapshot and direction. (engineering)

## T. Feature 3 — Buy/Sell Ticket
- [ ] T01 Open from Watchlist and Holdings, correct stock prefilled.
- [ ] T02 Buy/Sell selector, quantity field, live LTP, projected amount, cash and available holdings shown.
- [x] T03 Tick while ticket open updates LTP and projected value without resetting input.
- [x] T04 Blank, zero, negative, fractional, nonnumeric and oversized quantity rejected inline; no order placed.
- [x] T05 Buy exceeding available balance rejected; exact-balance buy accepted if price unchanged at execution.
- [x] T06 Sell exceeding held quantity or selling unowned stock rejected; exact-quantity sell accepted.
- [x] T07 Successful Buy captures latest LTP at execution (not stale form value), debits exact amount, creates holding, records order.
- [x] T08 Second Buy for same symbol updates quantity and weighted average correctly.
- [x] T09 Partial Sell decreases quantity, preserves proportional cost basis and credits proceeds (sell-credit assumption).
- [x] T10 Full Sell removes holding, credits proceeds and records order; no negative qty/cash.
- [x] T11 Price rises after preview so cash becomes insufficient: execution revalidates and rejects without mutations.
- [x] T12 Confirmation shows immutable execution symbol, side, quantity, price and total; live ticks do not alter receipt.
- [x] T13 Double tap/concurrent submissions do not duplicate same request or overspend/oversell; repository serializes writes. (engineering)
- [x] T14 Failed transaction rolls back wallet, holding and order; no false confirmation; retry possible. (engineering)
- [x] T15 Cold restart restores exact cash, holdings and order history; wallet not reset.
- [x] T16 History shows successful orders with immutable fill details, no rejected orders represented as filled.

## H. Feature 4 — Holdings
- [x] H01 Empty portfolio shows empty state and zero totals.
- [ ] H02 Each holding row shows symbol, quantity, average cost, LTP, current value, P&L INR and %.
- [x] H03 Buy immediately creates/updates row; full Sell removes it without manual refresh.
- [x] H04 Live LTP/P&L updates as ticks arrive without re-fetching or rebuilding entire list unnecessarily.
- [x] H05 Default P&L descending; selectable symbol and current value sorting work (document direction and P&L metric).
- [x] H06 P&L ranking changes correctly when prices cross; stable row keys preserve symbol binding.
- [x] H07 Summary shows total invested, current value, total P&L INR and %; equals row sums at one consistent revision; aggregate % weighted by investment.
- [ ] H08 Tapping holding opens correct prefilled ticket.
- [x] H09 Holdings persist after cold restart, live fields recomputed from shared current prices.
- [ ] H10 All 10 held stocks remain smooth when scrolling under >=50 ticks/sec aggregate; no visible jank on tested device.

## F. Financial correctness and data integrity
- [x] F01 Money stored as integer paise; doubles not used for authoritative accounting; overflow rejected. (engineering)
- [x] F02 Buy 3 @ ₹100.10 + 2 @ ₹110.20 => 5 shares, ₹520.70 invested, ₹104.14 average.
- [x] F03 At ₹120.30 LTP, preceding holding => ₹601.50 current, ₹80.80 P&L, ~15.52%.
- [x] F04 Sell 2 @ ₹120.30 => ₹240.60 proceeds, 3 shares left, ₹312.42 cost basis, ₹99,719.90 cash from ₹1,00,000 starting balance.
- [x] F05 Buy 3 @ ₹100.01 + 1 @ ₹100.02 => exact cost ₹400.05, not rounded average × qty; partial sells allocate paise deterministically and full sell clears cost.
- [x] F06 Negative and positive P&L, zero portfolio and zero denominator display correctly, no NaN/Infinity.
- [x] F07 Multi-holding aggregate P&L and weighted % match exact cost/current values; cash excluded.
- [x] F08 Decimal prices display 2 decimals with correct INR and signs; no floating-point artifacts.
- [x] F09 Watchlist writes transactional where necessary; order/wallet/holding write is atomic; real temp database rollback tested. (engineering)
- [x] F10 Startup/storage failure is recoverable without destructive reset; rapid mutations do not lose updates. (engineering)

## U. UI, lifecycle and performance
- [ ] U01 Dense data readable with aligned numbers, accessible gain/loss signs and contrast, clear navigation.
- [x] U02 Small screen, keyboard, larger text and safe areas tested; no RenderFlex overflow. (engineering)
- [ ] U03 Loading, empty, error and retry states where appropriate; no uncaught errors during rapid navigation. (engineering)
- [ ] U04 Profile run, normal and stress: scroll Market, reorder Watchlist, edit ticket, scroll Holdings with 10 positions; record device, measured ticks, frame timeline and observed jank.
- [x] U05 Use rebuild tracking / targeted widget test for isolated quote updates; unrelated cells stable, legitimate sort structural changes allowed.
- [x] U06 Background/resume and navigation verified; shared feed/current cache and subscription cleanup correct. (engineering)
- [x] U07 Record performance results and limitations, do not infer performance success from debug build or source inspection alone. (engineering)

## Q. Automated verification
- [x] Q01 `dart format --output=none --set-exit-if-changed lib test integration_test` passes.
- [x] Q02 `flutter analyze` passes without unresolved issues.
- [x] Q03 `flutter test` passes with meaningful unit, BLoC, repository/database and widget tests covering W/M/T/H/F.
- [x] Q04 `flutter test integration_test` passes on supported device (use device ID if needed).
- [ ] Q05 `flutter build apk --debug` succeeds and actual run smoke test completed. (engineering)
- [x] Q06 Verification report includes exact commands, test counts/results, profile observations, failures, blockers and NOT RUN items; no invented evidence.

## S. Submission
- [x] S01 README.md includes exact run instructions and prerequisites; reviewer can clone and run with `flutter pub get` and `flutter run`.
- [x] S02 README documents architecture, tick data flow, money rules, DB transaction, assumptions, performance and limitations. (submission enhancement)
- [ ] S03 Meaningful real incremental Git commits; no secrets, private email/PDF or personal data in public source.
- [ ] S04 Public GitHub repository contains full runnable source, lockfile, tests and README; verify link in signed-out browser.
- [ ] S05 Short walkthrough video (Loom or screen recording) demonstrates all four features end-to-end; include watchlist create/reorder/restart, normal/stress feed, buy/sell/validation, holdings P&L/sort, persistence.
- [ ] S06 Verify video access, attach video to submission, include public GitHub link, submit on/before Friday 11 December 2026.
