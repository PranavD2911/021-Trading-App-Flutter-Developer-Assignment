import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/app/di/injection.dart';
import 'package:trading_app/core/widgets/error_state.dart';
import 'package:trading_app/core/widgets/simulated_banner.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BootstrapApp());
}

class BootstrapApp extends StatefulWidget {
  const BootstrapApp({super.key, this.start});

  /// Test hook. Production uses [configureDependencies].
  final Future<void> Function()? start;

  @override
  State<BootstrapApp> createState() => _BootstrapAppState();
}

class _BootstrapAppState extends State<BootstrapApp> {
  Object? _error;
  var _ready = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() {
      _error = null;
      _ready = false;
    });
    try {
      if (widget.start != null) {
        await widget.start!();
      } else {
        await configureDependencies();
      }
      if (!mounted) {
        return;
      }
      setState(() => _ready = true);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) {
      return const TradingApp();
    }
    return MaterialApp(
      title: 'Simulated Trading',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8FB8FF),
          brightness: Brightness.dark,
        ),
      ),
      home: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SimulatedTradingBanner(),
            Expanded(
              child: _error == null
                  ? const Center(child: CircularProgressIndicator())
                  : ErrorState(
                      message:
                          'The trading database could not be opened. Nothing was reset.\n$_error',
                      onRetry: _start,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
