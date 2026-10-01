import 'package:flutter/material.dart';

/// Brand and semantic colors shared by the BC Profession interface.
abstract final class BcPalette {
  static const brandPurple = Color(0xFF6D28D9);

  // Warm neutral surfaces and dusty plum accents keep light screens calm.
  static const lightBackground = Color(0xFFF6F2ED);
  static const lightSurface = Color(0xFFFFFCF8);
  static const lightText = Color(0xFF302D35);
  static const lightMuted = Color(0xFF665F68);
  static const lightOutline = Color(0xFF928791);
  static const lightOutlineVariant = Color(0xFFDED4CC);
  static const lightPrimary = Color(0xFF75528E);
  static const lightPrimaryContainer = Color(0xFFEDE4F0);

  static const darkBackground = Color(0xFF141118);
  static const darkSurface = Color(0xFF201A25);
  static const darkText = Color(0xFFF5F3FF);
  static const darkMuted = Color(0xFFC5BBCD);
  static const darkOutline = Color(0xFFA99FB2);
  static const darkOutlineVariant = Color(0xFF49414F);
  static const darkPrimary = Color(0xFFC4B5FD);
}

/// Material 3 themes for BC Profession.
abstract final class BcTheme {
  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = _colorScheme(brightness);
    final background = isDark
        ? BcPalette.darkBackground
        : BcPalette.lightBackground;

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );

    final textTheme = base.textTheme
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface)
        .copyWith(
          displaySmall: base.textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.12,
            letterSpacing: -0.8,
          ),
          headlineMedium: base.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.18,
            letterSpacing: -0.4,
          ),
          headlineSmall: base.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
          titleLarge: base.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
          titleMedium: base.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          bodyLarge: base.textTheme.bodyLarge?.copyWith(height: 1.5),
          bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.45),
          labelLarge: base.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        );

    const controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    );
    const controlPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);

    return base.copyWith(
      textTheme: textTheme,
      focusColor: scheme.primary.withValues(alpha: 0.14),
      hoverColor: scheme.primary.withValues(alpha: isDark ? 0.08 : 0.05),
      splashColor: scheme.primary.withValues(alpha: isDark ? 0.10 : 0.07),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: scheme.primary,
        selectionColor: scheme.primary.withValues(alpha: isDark ? 0.24 : 0.18),
        selectionHandleColor: scheme.primary,
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        floatingLabelStyle: TextStyle(
          color: scheme.primary,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        errorMaxLines: 2,
        border: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(
            color: isDark ? scheme.outline : scheme.outlineVariant,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: controlPadding,
          shape: controlShape,
          textStyle: textTheme.labelLarge?.copyWith(fontSize: 16),
          disabledBackgroundColor: scheme.onSurface.withValues(alpha: 0.12),
          disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.38),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: controlPadding,
          foregroundColor: scheme.primary,
          side: BorderSide(
            color: isDark ? scheme.outline : scheme.outlineVariant,
          ),
          shape: controlShape,
          textStyle: textTheme.labelLarge?.copyWith(fontSize: 16),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          foregroundColor: scheme.primary,
          shape: controlShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size.square(48),
          foregroundColor: scheme.onSurfaceVariant,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(16)),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
            size: 24,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        elevation: 0,
        minWidth: 72,
        minExtendedWidth: 232,
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: scheme.primary, size: 24),
        unselectedIconTheme: IconThemeData(
          color: scheme.onSurfaceVariant,
          size: 24,
        ),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        elevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        elevation: 8,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        elevation: 8,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        elevation: 6,
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: TextStyle(color: scheme.onInverseSurface),
        actionTextColor: scheme.inversePrimary,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: const BorderRadius.all(Radius.circular(8)),
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: scheme.onInverseSurface,
        ),
      ),
    );
  }

  static ColorScheme _colorScheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final seeded = ColorScheme.fromSeed(
      seedColor: BcPalette.brandPurple,
      brightness: brightness,
    );

    if (isDark) {
      return seeded.copyWith(
        primary: BcPalette.darkPrimary,
        onPrimary: const Color(0xFF2E1065),
        primaryContainer: const Color(0xFF4C1D95),
        onPrimaryContainer: const Color(0xFFEDE9FE),
        secondary: const Color(0xFFA5B4FC),
        onSecondary: const Color(0xFF1E1B4B),
        secondaryContainer: const Color(0xFF312E81),
        onSecondaryContainer: const Color(0xFFE0E7FF),
        tertiary: const Color(0xFF5EEAD4),
        onTertiary: const Color(0xFF134E4A),
        tertiaryContainer: const Color(0xFF115E59),
        onTertiaryContainer: const Color(0xFFCCFBF1),
        error: const Color(0xFFFFB4AB),
        onError: const Color(0xFF690005),
        errorContainer: const Color(0xFF93000A),
        onErrorContainer: const Color(0xFFFFDAD6),
        surface: BcPalette.darkSurface,
        onSurface: BcPalette.darkText,
        surfaceDim: BcPalette.darkBackground,
        surfaceBright: const Color(0xFF3A2F43),
        surfaceContainerLowest: const Color(0xFF100D13),
        surfaceContainerLow: const Color(0xFF1A161F),
        surfaceContainer: const Color(0xFF241D29),
        surfaceContainerHigh: const Color(0xFF302638),
        surfaceContainerHighest: const Color(0xFF3A2F43),
        onSurfaceVariant: BcPalette.darkMuted,
        outline: BcPalette.darkOutline,
        outlineVariant: BcPalette.darkOutlineVariant,
        inverseSurface: const Color(0xFFFFFFFF),
        onInverseSurface: const Color(0xFF1F2937),
        inversePrimary: BcPalette.brandPurple,
        shadow: Colors.black,
        scrim: Colors.black,
        surfaceTint: Colors.transparent,
      );
    }

    return seeded.copyWith(
      primary: BcPalette.lightPrimary,
      onPrimary: Colors.white,
      primaryContainer: BcPalette.lightPrimaryContainer,
      onPrimaryContainer: const Color(0xFF45334F),
      secondary: const Color(0xFF716A8A),
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFEDE8F1),
      onSecondaryContainer: const Color(0xFF423B50),
      tertiary: const Color(0xFF52746C),
      onTertiary: Colors.white,
      tertiaryContainer: const Color(0xFFE4EDE5),
      onTertiaryContainer: const Color(0xFF314C43),
      error: const Color(0xFFA84E45),
      onError: Colors.white,
      errorContainer: const Color(0xFFF5E3DE),
      onErrorContainer: const Color(0xFF713832),
      surface: BcPalette.lightSurface,
      onSurface: BcPalette.lightText,
      surfaceDim: const Color(0xFFE7E0D8),
      surfaceBright: BcPalette.lightSurface,
      surfaceContainerLowest: BcPalette.lightSurface,
      surfaceContainerLow: const Color(0xFFF5F0EA),
      surfaceContainer: const Color(0xFFEFE9E2),
      surfaceContainerHigh: const Color(0xFFE9E2D9),
      surfaceContainerHighest: const Color(0xFFE3DBD1),
      onSurfaceVariant: BcPalette.lightMuted,
      outline: BcPalette.lightOutline,
      outlineVariant: BcPalette.lightOutlineVariant,
      inverseSurface: const Color(0xFF353039),
      onInverseSurface: BcPalette.lightSurface,
      inversePrimary: BcPalette.darkPrimary,
      shadow: const Color(0xFF372F30),
      scrim: Colors.black,
      surfaceTint: Colors.transparent,
    );
  }
}
