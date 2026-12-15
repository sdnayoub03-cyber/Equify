import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Equify V12 / Shine: luminous surfaces, electric accents and restrained gloss.
abstract final class EquifySignature {
  static const ink = Color(0xff101f38);
  static const paper = Color(0xffffffff);
  static const canvas = Color(0xfff4f8ff);
  static const blue = Color(0xff0051e8);
  static const gray = Color(0xff8da2bf);
  static const night = Color(0xff071325);
  static const nightBlue = Color(0xff65baff);

  static ColorScheme colors(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return ColorScheme(
      brightness: brightness,
      primary: dark ? nightBlue : blue,
      onPrimary: dark ? const Color(0xff06172c) : paper,
      primaryContainer: dark ? const Color(0xff18385a) : const Color(0xffe3f0ff),
      onPrimaryContainer: dark ? const Color(0xffd9eeff) : const Color(0xff0642ac),
      secondary: dark ? const Color(0xffb8d1ed) : const Color(0xff405a7a),
      onSecondary: dark ? ink : paper,
      secondaryContainer: dark ? const Color(0xff1b3555) : const Color(0xffe5f0ff),
      onSecondaryContainer: dark ? const Color(0xffedf6ff) : ink,
      tertiary: dark ? nightBlue : blue,
      onTertiary: dark ? ink : paper,
      tertiaryContainer: dark ? const Color(0xff18385a) : const Color(0xffe3f0ff),
      onTertiaryContainer: dark ? const Color(0xffd9eeff) : const Color(0xff0642ac),
      error: dark ? const Color(0xffffb4ab) : const Color(0xffb42318),
      onError: dark ? const Color(0xff660d05) : paper,
      errorContainer: dark ? const Color(0xff421d19) : const Color(0xfffce9e7),
      onErrorContainer: dark ? const Color(0xffffdad5) : const Color(0xff842119),
      surface: dark ? const Color(0xff10233d) : paper,
      onSurface: dark ? const Color(0xfff6faff) : ink,
      onSurfaceVariant: dark ? const Color(0xffb8c9df) : const Color(0xff4e6480),
      outline: dark ? const Color(0xff8ba2be) : const Color(0xff6c809a),
      outlineVariant: dark ? const Color(0xff284a70) : const Color(0xffd5e6fa),
      shadow: night,
      scrim: night,
      inverseSurface: dark ? const Color(0xffedf6ff) : ink,
      onInverseSurface: dark ? ink : paper,
      inversePrimary: dark ? blue : nightBlue,
      surfaceTint: Colors.transparent,
      surfaceDim: dark ? night : const Color(0xffdeecff),
      surfaceBright: dark ? const Color(0xff1b3555) : paper,
      surfaceContainerLowest: dark ? night : paper,
      surfaceContainerLow: dark ? const Color(0xff10233d) : paper,
      surfaceContainer: dark ? const Color(0xff132640) : canvas,
      surfaceContainerHigh: dark ? const Color(0xff173253) : const Color(0xffedf6ff),
      surfaceContainerHighest: dark ? const Color(0xff234568) : const Color(0xffdcecff),
    );
  }

  static ThemeData theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = colors(brightness);
    final surface = dark ? const Color(0xff10233d) : paper;
    final border = BorderSide(color: scheme.outlineVariant);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    final inputBorder = OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: border);
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: 'Inter',
      scaffoldBackgroundColor: dark ? night : canvas,
      splashFactory: InkRipple.splashFactory, visualDensity: VisualDensity.standard);
    final text = base.textTheme;
    return base.copyWith(
      textTheme: text.copyWith(
        displayMedium: text.displayMedium?.copyWith(fontSize: 48, fontWeight: FontWeight.w800, letterSpacing: -2.2),
        displaySmall: text.displaySmall?.copyWith(fontSize: 37, fontWeight: FontWeight.w700, letterSpacing: -1.6),
        headlineMedium: text.headlineMedium?.copyWith(fontSize: 29, fontWeight: FontWeight.w700, letterSpacing: -.9, height: 1.18),
        headlineSmall: text.headlineSmall?.copyWith(fontSize: 23, fontWeight: FontWeight.w700, letterSpacing: -.5),
        titleLarge: text.titleLarge?.copyWith(fontSize: 19, fontWeight: FontWeight.w600, letterSpacing: -.3),
        titleMedium: text.titleMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: -.15),
        titleSmall: text.titleSmall?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        bodyMedium: text.bodyMedium?.copyWith(fontSize: 14, height: 1.45, letterSpacing: 0),
        bodySmall: text.bodySmall?.copyWith(fontSize: 12, height: 1.4, color: scheme.onSurfaceVariant),
        labelLarge: text.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0),
        labelMedium: text.labelMedium?.copyWith(fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface, foregroundColor: scheme.onSurface,
        elevation: 0, scrolledUnderElevation: 0, surfaceTintColor: Colors.transparent,
        shape: Border(bottom: border), centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(fontSize: 21, fontWeight: FontWeight.w700, color: scheme.onSurface, letterSpacing: -.6),
        systemOverlayStyle: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
          statusBarColor: surface, systemNavigationBarColor: surface,
          systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark),
      ),
      cardTheme: CardThemeData(color: surface, surfaceTintColor: Colors.transparent,
        elevation: dark ? 2 : 3, shadowColor: (dark ? const Color(0xff001020) : const Color(0xff98b6ef)).withValues(alpha: .28),
        margin: const EdgeInsets.symmetric(vertical: 5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: border)),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true, fillColor: surface, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
        border: inputBorder, enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(borderSide: BorderSide(color: scheme.primary, width: 1.5)),
        errorBorder: inputBorder.copyWith(borderSide: BorderSide(color: scheme.error)),
        focusedErrorBorder: inputBorder.copyWith(borderSide: BorderSide(color: scheme.error, width: 1.5)),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant), prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
      ),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
        backgroundColor: scheme.primary, foregroundColor: scheme.onPrimary, shape: shape,
        elevation: 3, shadowColor: scheme.primary.withValues(alpha: .42),
        minimumSize: const Size(44, 48), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        textStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 14))),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
        foregroundColor: scheme.onSurface, backgroundColor: surface, shape: shape, side: border,
        minimumSize: const Size(44, 46), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        textStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 14))),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(
        foregroundColor: scheme.primary, shape: shape, textStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600))),
      navigationBarTheme: NavigationBarThemeData(height: 66, backgroundColor: surface,
        surfaceTintColor: Colors.transparent, elevation: 4, indicatorColor: scheme.primaryContainer,
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(size: 23,
          color: states.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant)),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(fontFamily: 'Inter', fontSize: 12,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant))),
      listTileTheme: ListTileThemeData(iconColor: scheme.onSurfaceVariant,
        textColor: scheme.onSurface, selectedColor: scheme.primary, selectedTileColor: scheme.primaryContainer,
        titleTextStyle: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: scheme.onSurface),
        subtitleTextStyle: TextStyle(fontFamily: 'Inter', fontSize: 12, height: 1.4, color: scheme.onSurfaceVariant),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2)),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1, space: 1),
      chipTheme: base.chipTheme.copyWith(backgroundColor: surface, selectedColor: scheme.primaryContainer,
        side: border, shape: shape, checkmarkColor: scheme.primary, labelStyle: TextStyle(color: scheme.onSurface, fontWeight: FontWeight.w500)),
      dialogTheme: DialogThemeData(backgroundColor: surface, surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: surface, surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16)))),
      popupMenuTheme: PopupMenuThemeData(color: surface, surfaceTintColor: Colors.transparent, shape: shape),
      badgeTheme: BadgeThemeData(backgroundColor: scheme.primary, textColor: scheme.onPrimary),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
      snackBarTheme: SnackBarThemeData(backgroundColor: scheme.inverseSurface, contentTextStyle: TextStyle(color: scheme.onInverseSurface),
        behavior: SnackBarBehavior.floating, shape: shape),
    );
  }
}

class EquifyWordmark extends StatelessWidget {
  const EquifyWordmark({super.key, this.large = false});
  final bool large;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text.rich(TextSpan(text: 'equify', children: [TextSpan(text: '.', style: TextStyle(color: theme.colorScheme.primary))]),
      style: (large ? theme.textTheme.displayMedium : theme.textTheme.titleLarge)?.copyWith(
        fontWeight: FontWeight.w800, letterSpacing: large ? -2.2 : -.8,
        color: theme.colorScheme.onSurface));
  }
}

/// A single glossy hero surface. White text is readable across every stop.
class ShinePanel extends StatelessWidget {
  const ShinePanel({super.key, required this.child, this.padding = const EdgeInsets.all(18)});
  final Widget child;
  final EdgeInsetsGeometry padding;
  static const gradientColors = [Color(0xff0042be), Color(0xff075be0), Color(0xff0046c9)];
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 5),
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(16),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: gradientColors, stops: [0, .48, 1]),
      border: Border.all(color: const Color(0xff60a6ff), width: 1),
      boxShadow: const [BoxShadow(color: Color(0x44205cff), blurRadius: 18, offset: Offset(0, 6))]),
    child: ClipRRect(borderRadius: BorderRadius.circular(15),
      child: Stack(children: [
        Positioned.fill(child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Colors.white.withValues(alpha: .06), Colors.transparent], stops: const [0, .38]))))),
        Positioned(top: 0, left: 14, right: 14, child: Container(height: 1.5,
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, Color(0xffb9e6ff), Colors.transparent])))),
        Padding(padding: padding, child: child),
      ])),
  );
}

class WeeklyScoreCard extends StatelessWidget {
  const WeeklyScoreCard({super.key, required this.points, required this.completed});
  final int points, completed;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const foreground = Colors.white;
    return ShinePanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Expanded(child: Text('Cette semaine', style: TextStyle(color: foreground, fontWeight: FontWeight.w500))),
        const Icon(Icons.bolt_rounded, color: Color(0xffbfefff), size: 23)]),
      const SizedBox(height: 14),
      Text.rich(TextSpan(text: '$points', children: [TextSpan(text: ' pts', style: theme.textTheme.titleMedium?.copyWith(color: foreground))]),
        style: theme.textTheme.displaySmall?.copyWith(color: foreground, fontSize: 40)),
      const SizedBox(height: 6),
      Text('$completed corvée(s) terminée(s)', style: const TextStyle(color: foreground, fontSize: 13)),
    ]));
  }
}
