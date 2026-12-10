import 'package:material_ui/material_ui.dart';

/// Ocean teal: the app's base colour. Each trip re-tints screens with its own.
const seed = Color(0xFF0E7C86);

/// Sunset coral, used for highlights and calls to action.
const coral = Color(0xFFFF6B4A);

const fontFamily = 'Jakarta';

ThemeData buildTheme(Brightness brightness, {Color seedColor = seed}) {
  final dark = brightness == Brightness.dark;
  final base = ColorScheme.fromSeed(seedColor: seedColor, brightness: brightness);
  // Warm "sand" surfaces in light mode, deep "night sea" in dark mode.
  final scheme = base.copyWith(
    surface: dark ? const Color(0xFF0F1517) : const Color(0xFFFBF8F3),
    surfaceContainerLowest: dark ? const Color(0xFF0B1012) : Colors.white,
    surfaceContainerLow: dark ? const Color(0xFF161E21) : Colors.white,
    surfaceContainer: dark ? const Color(0xFF1B2427) : const Color(0xFFF4EFE7),
    surfaceContainerHigh: dark ? const Color(0xFF222C30) : const Color(0xFFEFE9E0),
    surfaceContainerHighest: dark ? const Color(0xFF2A3539) : const Color(0xFFE8E1D6),
    outlineVariant: dark ? const Color(0xFF34403F) : const Color(0xFFE2DACD),
  );

  final text = ThemeData(colorScheme: scheme, fontFamily: fontFamily).textTheme;

  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: fontFamily,
    textTheme: text.copyWith(
      headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.8),
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    ),
    scaffoldBackgroundColor: scheme.surface,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: fontFamily,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: scheme.onSurface,
        letterSpacing: -0.4,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: dark ? 0.6 : 0.7)),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainer,
      // Filled fields keep their floating label inside the fill (an outline
      // border would lift it onto the edge, half outside the field).
      border: const UnderlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16)), borderSide: BorderSide.none),
      enabledBorder: const UnderlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16)), borderSide: BorderSide.none),
      focusedBorder: UnderlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: UnderlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
      focusedErrorBorder: UnderlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith((states) => TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.error)
                ? scheme.error
                : states.contains(WidgetState.focused)
                    ? scheme.primary
                    : scheme.onSurfaceVariant,
          )),
      contentPadding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      side: BorderSide(color: scheme.outlineVariant),
      labelStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700, fontSize: 15),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      extendedTextStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w800, fontSize: 15),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      showDragHandle: true,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
  );
}

/// The same theme, tinted with a trip's colour.
ThemeData tripTheme(BuildContext context, int color) =>
    buildTheme(Theme.of(context).brightness, seedColor: Color(color));
