import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/widgets/simulated_banner.dart';

void main() {
  testWidgets('simulated trading banner is visible', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SimulatedTradingBanner())),
    );

    expect(find.textContaining('Simulated trading'), findsOneWidget);
  });
}
