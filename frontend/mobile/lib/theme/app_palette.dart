import 'package:material_ui/material_ui.dart';

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.primary,
    required this.onPrimary,
    required this.primaryStrong,
    required this.primarySoft,
    required this.primaryTint1,
    required this.primaryTint2,
    required this.bg,
    required this.surface,
    required this.text,
    required this.textSecondary,
    required this.borderInput,
    required this.divider,
    required this.offline,
    required this.onOffline,
    required this.error,
    required this.errorTint,
    required this.monitorSignal,
  });

  final Color primary;
  final Color onPrimary;

  final Color primaryStrong;

  final Color primarySoft;
  final Color primaryTint1;
  final Color primaryTint2;

  final Color bg;

  final Color surface;
  final Color text;

  final Color textSecondary;
  final Color borderInput;

  final Color divider;

  final Color offline;
  final Color onOffline;
  final Color error;
  final Color errorTint;

  final Color monitorSignal;

  static const light = AppPalette(
    primary: Color(0xFF0A7468),
    onPrimary: Color(0xFFFFFFFF),
    primaryStrong: Color(0xFF0A4F49),
    primarySoft: Color(0xFF8CC9C1),
    primaryTint1: Color(0xFFEFF7F5),
    primaryTint2: Color(0xFFD9EFEA),
    bg: Color(0xFFF4F5F7),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF0F1716),
    textSecondary: Color(0xFF5B6563),
    borderInput: Color(0xFF8A9592),
    divider: Color(0xFFE6E8EB),
    offline: Color(0xFFB45309),
    onOffline: Color(0xFFFFFFFF),
    error: Color(0xFFB91C1C),
    errorTint: Color(0xFFFEF2F2),
    monitorSignal: Color(0xFF5EE0CC),
  );

  Color get cardBorder => const Color(0xFFDDE1E3);

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) => this;
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
