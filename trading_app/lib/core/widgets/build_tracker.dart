import 'package:flutter/widgets.dart';

/// Counts builds without registering an inherited dependency.
///
/// Rows call [report] so tests can see which symbols rebuilt. Production
/// builds pay for one ancestor walk only when a tracker is present.
class BuildTracker extends InheritedWidget {
  const BuildTracker({required this.onBuild, required super.child, super.key});

  final void Function(String key) onBuild;

  static void report(BuildContext context, String key) {
    final tracker = context
        .getElementForInheritedWidgetOfExactType<BuildTracker>()
        ?.widget;
    if (tracker is BuildTracker) {
      tracker.onBuild(key);
    }
  }

  @override
  bool updateShouldNotify(BuildTracker oldWidget) => false;
}
