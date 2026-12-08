import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/constants/trading_constants.dart';

class SimulatedTradingBanner extends StatelessWidget {
  const SimulatedTradingBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(
              Icons.science_outlined,
              size: 18,
              color: colors.onTertiaryContainer,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                simulatedTradingLabel,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: colors.onTertiaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
