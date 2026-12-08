import 'package:material_ui/material_ui.dart';

@immutable
class TradeColors extends ThemeExtension<TradeColors> {
  const TradeColors({
    required this.gain,
    required this.loss,
    required this.gainFlash,
    required this.lossFlash,
  });

  final Color gain;
  final Color loss;
  final Color gainFlash;
  final Color lossFlash;

  @override
  TradeColors copyWith({
    Color? gain,
    Color? loss,
    Color? gainFlash,
    Color? lossFlash,
  }) {
    return TradeColors(
      gain: gain ?? this.gain,
      loss: loss ?? this.loss,
      gainFlash: gainFlash ?? this.gainFlash,
      lossFlash: lossFlash ?? this.lossFlash,
    );
  }

  @override
  TradeColors lerp(ThemeExtension<TradeColors>? other, double t) {
    if (other is! TradeColors) {
      return this;
    }
    return TradeColors(
      gain: Color.lerp(gain, other.gain, t)!,
      loss: Color.lerp(loss, other.loss, t)!,
      gainFlash: Color.lerp(gainFlash, other.gainFlash, t)!,
      lossFlash: Color.lerp(lossFlash, other.lossFlash, t)!,
    );
  }
}

ThemeData buildAppTheme() {
  const gain = Color(0xFF3DDC97);
  const loss = Color(0xFFFF8A80);
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF8FB8FF),
    brightness: Brightness.dark,
  ).copyWith(error: const Color(0xFFFFB4AB));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFF101418),
    appBarTheme: const AppBarTheme(centerTitle: false, elevation: 0),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primaryContainer,
    ),
    extensions: const [
      TradeColors(
        gain: gain,
        loss: loss,
        gainFlash: Color(0x553DDC97),
        lossFlash: Color(0x55FF8A80),
      ),
    ],
  );
}
