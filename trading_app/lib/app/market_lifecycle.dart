import 'package:flutter/widgets.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';

/// Pauses the single feed while the app is backgrounded and resumes it once.
class MarketLifecycleBinder extends StatefulWidget {
  const MarketLifecycleBinder({
    required this.repository,
    required this.child,
    super.key,
  });

  final MarketDataRepository repository;
  final Widget child;

  @override
  State<MarketLifecycleBinder> createState() => _MarketLifecycleBinderState();
}

class _MarketLifecycleBinderState extends State<MarketLifecycleBinder>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        widget.repository.pause();
      case AppLifecycleState.resumed:
        widget.repository.resume();
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
