import 'package:material_ui/material_ui.dart';

import '../widgets/app_backdrop.dart';
import 'app_palette.dart';

abstract final class AppLayout {
  static const double touchTarget = 56;

  static const double railBreakpoint = 840;

  static const double cardRadius = 20;

  static const double heroRadius = 26;

  static const double tileRadius = 14;

  static const double controlRadius = 12;

  static const double buttonRadius = 22;
}

const appFontFamily = 'PlusJakartaSans';

abstract final class AppTheme {
  static ThemeData light() {
    const p = AppPalette.light;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: p.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: p.primary,
          onPrimary: p.onPrimary,
          secondaryContainer: p.primaryTint2,
          onSecondaryContainer: p.primaryStrong,
          surface: p.surface,
          onSurface: p.text,
          onSurfaceVariant: p.textSecondary,
          error: p.error,
          outline: p.borderInput,
          outlineVariant: p.divider,
        );

    TextStyle style(double size, FontWeight weight, Color color) => TextStyle(
      fontFamily: appFontFamily,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.4,
      letterSpacing: 0,
    );
    final rawTextTheme = TextTheme(
      displaySmall: style(
        34,
        FontWeight.w700,
        p.text,
      ).copyWith(height: 1.1, letterSpacing: -1.2),
      headlineSmall: style(
        26,
        FontWeight.w700,
        p.text,
      ).copyWith(height: 1.15, letterSpacing: -0.8),
      titleLarge: style(
        19,
        FontWeight.w600,
        p.text,
      ).copyWith(height: 1.25, letterSpacing: -0.4),
      titleMedium: style(
        16,
        FontWeight.w700,
        p.text,
      ).copyWith(letterSpacing: -0.2),
      titleSmall: style(
        16,
        FontWeight.w700,
        p.text,
      ).copyWith(letterSpacing: -0.2),
      bodyLarge: style(16, FontWeight.w500, p.text),
      bodyMedium: style(15, FontWeight.w500, p.text),
      bodySmall: style(14, FontWeight.w500, p.textSecondary),
      labelLarge: style(16, FontWeight.w700, p.text),
      labelMedium: style(14, FontWeight.w700, p.text),
      labelSmall: style(12, FontWeight.w700, p.textSecondary),
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: appFontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: p.bg,
      textTheme: rawTextTheme,
      extensions: const [p],
      dividerTheme: DividerThemeData(color: p.divider, thickness: 1, space: 1),
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final e in const PageTransitionsTheme().builders.entries)
            e.key: BackdropPageTransitionsBuilder(e.value),
        },
      ),
    );
    final textTheme = base.textTheme;

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppLayout.buttonRadius),
    );

    OutlineInputBorder inputBorder(Color color, double width) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppLayout.controlRadius),
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        foregroundColor: p.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 4,
        shape: Border(bottom: BorderSide(color: p.cardBorder)),
        toolbarHeight: 64,
        titleTextStyle: textTheme.titleLarge,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.onPrimary,
          disabledBackgroundColor: p.divider,
          disabledForegroundColor: p.textSecondary,
          minimumSize: const Size.fromHeight(AppLayout.touchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.primary,
          backgroundColor: p.surface,
          minimumSize: const Size(0, AppLayout.touchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          side: BorderSide(color: p.primarySoft),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primary,
          minimumSize: const Size(0, 48),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: p.text),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        hintStyle: textTheme.bodyLarge?.copyWith(color: p.textSecondary),
        prefixIconColor: p.textSecondary,
        suffixIconColor: p.textSecondary,
        border: inputBorder(p.borderInput, 1),
        enabledBorder: inputBorder(p.borderInput, 1),
        focusedBorder: inputBorder(p.primary, 2),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.primaryTint2,
        indicatorShape: const StadiumBorder(),
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? textTheme.labelSmall?.copyWith(color: p.primaryStrong)
              : textTheme.labelSmall,
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? p.primaryStrong
                : p.textSecondary,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: p.surface,
        indicatorColor: p.primaryTint2,
        selectedIconTheme: IconThemeData(color: p.primaryStrong),
        unselectedIconTheme: IconThemeData(color: p.textSecondary),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: p.primaryStrong,
        ),
        unselectedLabelTextStyle: textTheme.bodySmall,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppLayout.heroRadius),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppLayout.heroRadius),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.primaryStrong,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: p.surface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppLayout.controlRadius),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.primary,
        foregroundColor: p.onPrimary,
        elevation: 2,
        highlightElevation: 3,
        extendedTextStyle: textTheme.labelLarge,
        shape: buttonShape,
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppLayout.cardRadius),
          side: BorderSide(color: p.cardBorder),
        ),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: textTheme.titleMedium,
        subtitleTextStyle: textTheme.bodySmall,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppLayout.tileRadius),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.surface : p.borderInput,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.primary : p.divider,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primary),
    );
  }
}
