import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/constants/stock_universe.dart';
import 'package:trading_app/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('opens the simulated app and shows the market', (tester) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    app.main();
    // The bootstrap screen already shows the banner. Wait for the shell.
    await _until(tester, find.text('Holdings'));
    expect(find.textContaining('Simulated trading'), findsWidgets);

    await tester.tap(find.text('Market'));
    await tester.pump(const Duration(milliseconds: 300));
    for (final symbol in StockUniverse.symbols) {
      expect(find.text(symbol), findsOneWidget);
    }
    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('Stress'), findsOneWidget);

    await tester.tap(find.text('Stress'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Normal'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });
}

Future<void> _until(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 40; attempt++) {
    await tester.pump(const Duration(milliseconds: 200));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  fail('Timed out waiting for $finder');
}
