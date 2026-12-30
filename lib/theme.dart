import 'package:material_ui/material_ui.dart';

/// The one colour every screen is derived from.
const seedColor = Color(0xFF3F51B5);

/// The light background the app was designed on, and its dark counterpart.
const lightBackground = Color(0xFFF6F7FB);
const darkBackground = Color(0xFF10131A);

/// Light and dark are the same palette: the same seed, the same card radius,
/// the same background relationship. Only the brightness changes, so nothing
/// in the app needs a second, unrelated theme.
ThemeData habitTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: seedColor,
    brightness: brightness,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? darkBackground : lightBackground,
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark ? scheme.surfaceContainerHigh : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? scheme.surfaceContainer : Colors.white,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? darkBackground : lightBackground,
      surfaceTintColor: Colors.transparent,
    ),
  );
}

/// Colours the screens use that a [ColorScheme] does not name directly.
extension HabitColors on ColorScheme {
  /// Track behind the today progress ring.
  Color get ringTrack => surfaceContainerHighest;

  /// The habit colour, at the weight it is used behind the emoji.
  Color habitTint(int argb) => Color(argb).withValues(alpha: 0.15);
}

extension HabitTheme on ThemeData {
  /// The surface a card or a stat tile sits on, in either brightness.
  Color get cardSurface => cardTheme.color ?? colorScheme.surface;
}
