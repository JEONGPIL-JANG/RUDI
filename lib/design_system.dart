import 'dart:math' as math;

import 'package:flutter/material.dart';

abstract final class RudiColors {
  static const midnightCanvas = Color(0xFF05060F);
  static const steelPlate = Color(0xFF2F343E);
  static const fogVeil = Color(0xFF9DA7BA);
  static const moonMist = Color(0xFFC7D3EA);
  static const frostGlow = Color(0xFFD1E4FA);
  static const iceHighlight = Color(0xFFD8ECF8);
  static const skywashBlue = Color(0xFF98C0EF);
  static const pureWhite = Color(0xFFFFFFFF);
  static const voidViolet = Color(0xFF663AF3);
  static const blueprintBlue = Color(0xFFB6D9FC);
  static const gridlineBlue = Color(0xFF3F4959);
  static const glassEdge = Color(0x1FBAD7F7);
  static const luminousFill = Color(0x1FC7D3EA);
  static const glassSurface = Color(0x0FBAD6F7);
  static const deepGlass = Color(0xF705060F);
}

ThemeData buildRudiTheme() {
  const scheme = ColorScheme.dark(
    primary: RudiColors.frostGlow,
    onPrimary: RudiColors.midnightCanvas,
    primaryContainer: RudiColors.luminousFill,
    onPrimaryContainer: RudiColors.frostGlow,
    secondary: RudiColors.moonMist,
    onSecondary: RudiColors.midnightCanvas,
    secondaryContainer: RudiColors.steelPlate,
    onSecondaryContainer: RudiColors.frostGlow,
    surface: RudiColors.midnightCanvas,
    surfaceDim: RudiColors.midnightCanvas,
    surfaceBright: RudiColors.steelPlate,
    surfaceContainerLowest: Color(0xFF03040A),
    surfaceContainerLow: Color(0xFF0A0C16),
    surfaceContainer: Color(0xFF10131F),
    surfaceContainerHigh: Color(0xFF171B27),
    surfaceContainerHighest: RudiColors.steelPlate,
    onSurface: RudiColors.frostGlow,
    onSurfaceVariant: RudiColors.moonMist,
    outline: RudiColors.fogVeil,
    outlineVariant: RudiColors.glassEdge,
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
  );

  final baseText = ThemeData.dark(useMaterial3: true).textTheme.apply(
    bodyColor: RudiColors.frostGlow,
    displayColor: RudiColors.iceHighlight,
  );
  final textTheme = baseText.copyWith(
    displayLarge: baseText.displayLarge?.copyWith(
      color: RudiColors.iceHighlight,
      fontWeight: FontWeight.w500,
      height: 1.17,
    ),
    displayMedium: baseText.displayMedium?.copyWith(
      color: RudiColors.iceHighlight,
      fontWeight: FontWeight.w500,
      height: 1.17,
    ),
    headlineLarge: baseText.headlineLarge?.copyWith(
      color: RudiColors.iceHighlight,
      fontWeight: FontWeight.w500,
      height: 1.14,
    ),
    headlineMedium: baseText.headlineMedium?.copyWith(
      color: RudiColors.iceHighlight,
      fontWeight: FontWeight.w500,
      height: 1.14,
    ),
    headlineSmall: baseText.headlineSmall?.copyWith(
      color: RudiColors.iceHighlight,
      fontWeight: FontWeight.w500,
      height: 1.17,
      letterSpacing: -0.24,
    ),
    titleLarge: baseText.titleLarge?.copyWith(
      color: RudiColors.frostGlow,
      fontWeight: FontWeight.w600,
    ),
    titleMedium: baseText.titleMedium?.copyWith(
      color: RudiColors.frostGlow,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: baseText.bodyLarge?.copyWith(
      color: RudiColors.frostGlow,
      height: 1.5,
      letterSpacing: -0.16,
    ),
    bodyMedium: baseText.bodyMedium?.copyWith(
      color: RudiColors.frostGlow,
      height: 1.5,
      letterSpacing: -0.14,
    ),
    bodySmall: baseText.bodySmall?.copyWith(
      color: RudiColors.moonMist,
      height: 1.43,
    ),
    labelLarge: baseText.labelLarge?.copyWith(
      color: RudiColors.pureWhite,
      fontWeight: FontWeight.w500,
    ),
  );

  const pillShape = StadiumBorder(
    side: BorderSide(color: RudiColors.glassEdge),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    textTheme: textTheme,
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: RudiColors.deepGlass,
    dividerColor: RudiColors.glassEdge,
    splashColor: RudiColors.luminousFill,
    highlightColor: RudiColors.luminousFill,
    cardTheme: const CardThemeData(
      color: RudiColors.glassSurface,
      surfaceTintColor: Colors.transparent,
      shadowColor: Color(0xB306060E),
      elevation: 8,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        side: BorderSide(color: RudiColors.glassEdge),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xE805060F),
      foregroundColor: RudiColors.frostGlow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xF205060F),
      indicatorColor: RudiColors.luminousFill,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStatePropertyAll(
        textTheme.labelMedium?.copyWith(color: RudiColors.moonMist),
      ),
      iconTheme: const WidgetStatePropertyAll(
        IconThemeData(color: RudiColors.frostGlow),
      ),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: Color(0xF205060F),
      indicatorColor: RudiColors.luminousFill,
      selectedIconTheme: IconThemeData(color: RudiColors.iceHighlight),
      unselectedIconTheme: IconThemeData(color: RudiColors.fogVeil),
      selectedLabelTextStyle: TextStyle(color: RudiColors.frostGlow),
      unselectedLabelTextStyle: TextStyle(color: RudiColors.fogVeil),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        foregroundColor: const WidgetStatePropertyAll(RudiColors.pureWhite),
        backgroundColor: const WidgetStatePropertyAll(RudiColors.luminousFill),
        overlayColor: WidgetStatePropertyAll(
          RudiColors.frostGlow.withValues(alpha: 0.10),
        ),
        side: const WidgetStatePropertyAll(
          BorderSide(color: RudiColors.glassEdge),
        ),
        shape: const WidgetStatePropertyAll(pillShape),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
      ),
    ),
    outlinedButtonTheme: const OutlinedButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStatePropertyAll(RudiColors.frostGlow),
        side: WidgetStatePropertyAll(BorderSide(color: RudiColors.glassEdge)),
        shape: WidgetStatePropertyAll(pillShape),
        padding: WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
      ),
    ),
    textButtonTheme: const TextButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStatePropertyAll(RudiColors.frostGlow),
        shape: WidgetStatePropertyAll(pillShape),
      ),
    ),
    iconButtonTheme: const IconButtonThemeData(
      style: ButtonStyle(shape: WidgetStatePropertyAll(CircleBorder())),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Color(0x0FC7D3EA),
      labelStyle: TextStyle(color: RudiColors.moonMist),
      hintStyle: TextStyle(color: RudiColors.fogVeil),
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(6)),
        borderSide: BorderSide(color: RudiColors.glassEdge),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(6)),
        borderSide: BorderSide(color: RudiColors.glassEdge),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(6)),
        borderSide: BorderSide(color: Color(0x3DBAD7F7)),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: RudiColors.deepGlass,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        side: BorderSide(color: RudiColors.glassEdge),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: RudiColors.deepGlass,
      modalBackgroundColor: RudiColors.deepGlass,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        side: BorderSide(color: RudiColors.glassEdge),
      ),
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: RudiColors.deepGlass,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        side: BorderSide(color: RudiColors.glassEdge),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: RudiColors.steelPlate,
      contentTextStyle: TextStyle(color: RudiColors.pureWhite),
      behavior: SnackBarBehavior.floating,
      shape: StadiumBorder(side: BorderSide(color: RudiColors.glassEdge)),
    ),
    dividerTheme: const DividerThemeData(color: RudiColors.glassEdge),
    expansionTileTheme: const ExpansionTileThemeData(
      textColor: RudiColors.frostGlow,
      iconColor: RudiColors.frostGlow,
      collapsedTextColor: RudiColors.moonMist,
      collapsedIconColor: RudiColors.moonMist,
    ),
  );
}

class RudiBackdrop extends StatelessWidget {
  const RudiBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: RudiColors.midnightCanvas,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _BackdropPainter()),
            ),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final haloRadius = math.min(size.width * 0.72, 720.0);
    final haloRect = Rect.fromCircle(
      center: Offset(size.width / 2, -haloRadius * 0.16),
      radius: haloRadius,
    );
    final halo = const RadialGradient(
      colors: <Color>[Color(0x527C91B6), Color(0x1F7C91B6), Colors.transparent],
      stops: <double>[0, 0.42, 1],
    ).createShader(haloRect);
    canvas.drawRect(haloRect, Paint()..shader = halo);

    final gridPaint = Paint()
      ..color = RudiColors.gridlineBlue.withValues(alpha: 0.14)
      ..strokeWidth = 1;
    const spacing = 88.0;
    for (double x = 0; x <= size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y <= size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
