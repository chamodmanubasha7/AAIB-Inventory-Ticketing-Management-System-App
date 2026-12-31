import 'package:material_ui/material_ui.dart';

/// Colours of the website (frontend/assets/css/style.css)
abstract final class Palette {
  static const ink = Color(0xFF14233D), ink2 = Color(0xFF55617A), menu = Color(0xFF32405A), menuIcon = Color(0xFF6D7A92);
  static const line = Color(0xFFE3E7EE), line2 = Color(0xFFEEF1F5), field = Color(0xFFCDD4DF), head = Color(0xFFFAFBFD), bg = Color(0xFFF5F7FA);
  static const accent = Color(0xFF1F5FC6), accentDark = Color(0xFF174A9C), accentSoft = Color(0xFFE9F0FC), avatar = Color(0xFFDBE5F6);
  static const good = Color(0xFF146C43), goodSoft = Color(0xFFE3F4EA), warn = Color(0xFF8A5300), warnSoft = Color(0xFFFDF0D9);
  static const bad = Color(0xFFB42318), badSoft = Color(0xFFFDECEB), info = Color(0xFF1B57B0), infoSoft = Color(0xFFE6EFFC), mute = Color(0xFF55617A), muteSoft = Color(0xFFEDF0F4);
  static const count = Color(0xFFC92A1E);
}

/// 1 rem of the website
const rem = 16.0;

ThemeData appTheme() {
  const small = BorderRadius.all(Radius.circular(8));
  final colors = ColorScheme.fromSeed(seedColor: Palette.accent).copyWith(
    primary: Palette.accent, surface: Colors.white, onSurface: Palette.ink, onSurfaceVariant: Palette.ink2, outline: Palette.field, outlineVariant: Palette.line,
    error: Palette.bad, errorContainer: Palette.badSoft, onErrorContainer: Palette.bad, surfaceTint: Colors.transparent,
  );
  const base = TextStyle(fontSize: .9 * rem, height: 1.5, color: Palette.ink, letterSpacing: 0);
  const button = TextStyle(fontFamily: 'Inter', fontSize: .87 * rem, fontWeight: FontWeight.w500);
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(borderRadius: small, borderSide: BorderSide(color: c, width: w));
  return ThemeData(
    colorScheme: colors,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: Palette.bg,
    textTheme: const TextTheme(
      bodyLarge: base, bodyMedium: base, bodySmall: TextStyle(fontSize: .79 * rem, color: Palette.ink2),
      titleLarge: TextStyle(fontSize: 1.5 * rem, fontWeight: FontWeight.w600, letterSpacing: -.3, height: 1.25, color: Palette.ink),
      titleMedium: TextStyle(fontSize: .95 * rem, fontWeight: FontWeight.w600, letterSpacing: -.1, height: 1.35, color: Palette.ink),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white, foregroundColor: Palette.ink, elevation: 0, scrolledUnderElevation: 0, centerTitle: false, toolbarHeight: 60, titleSpacing: 4,
      shape: Border(bottom: BorderSide(color: Palette.line)),
      titleTextStyle: TextStyle(fontFamily: 'Inter', fontSize: rem, fontWeight: FontWeight.w600, color: Palette.ink),
    ),
    drawerTheme: const DrawerThemeData(backgroundColor: Colors.white, width: 272, shape: RoundedRectangleBorder()),
    dividerTheme: const DividerThemeData(color: Palette.line2, space: 1, thickness: 1),
    cardTheme: const CardThemeData(
      elevation: 0, margin: EdgeInsets.zero, color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12)), side: BorderSide(color: Palette.line)),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14)))),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Colors.white, showDragHandle: true),
    popupMenuTheme: const PopupMenuThemeData(color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12)), side: BorderSide(color: Palette.line))),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: small)),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true, filled: true, fillColor: Colors.white, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: border(Palette.field), enabledBorder: border(Palette.field), focusedBorder: border(Palette.accent, 1.6), errorBorder: border(Palette.bad), focusedErrorBorder: border(Palette.bad, 1.6), disabledBorder: border(Palette.line),
      hintStyle: const TextStyle(color: Palette.ink2, fontSize: .89 * rem), helperStyle: const TextStyle(color: Palette.ink2, fontSize: .79 * rem), errorStyle: const TextStyle(color: Palette.bad, fontSize: .8 * rem), helperMaxLines: 6, errorMaxLines: 4,
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(44, 38), padding: const EdgeInsets.symmetric(horizontal: 13), shape: const RoundedRectangleBorder(borderRadius: small), textStyle: button)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 38), padding: const EdgeInsets.symmetric(horizontal: 13), foregroundColor: Palette.ink, backgroundColor: Colors.white, side: const BorderSide(color: Palette.field), shape: const RoundedRectangleBorder(borderRadius: small), textStyle: button)),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: Palette.accent, minimumSize: const Size(40, 36), padding: const EdgeInsets.symmetric(horizontal: 8), textStyle: button)),
  );
}

const _good = {'sent', 'available', 'active', 'approved', 'completed', 'resolved', 'received', 'excellent', 'good', 'issued', 'low', 'met', 'pass', 'repaired', 'serviced'};
const _info = {'allocated', 'assigned', 'in_progress', 'scheduled', 'dispatched', 'transfer_in', 'submitted', 'under_review', 'ordered', 'medium', 'receive', 'adjust_in', 'requested', 'accepted', 'running', 'working', 'open'};
const _warn = {'pending', 'further_inspection', 'under_maintenance', 'on_hold', 'partially_received', 'fair', 'high', 'reopened', 'low_stock', 'awaiting_approval', 'requires_attention', 'draft', 'created', 'fully_booked', 'paused'};
const _bad = {'failed', 'damaged', 'unserviceable', 'lost', 'rejected', 'critical', 'missed', 'overdue', 'fail', 'not_repairable'};

/// Text and background colour by tone: good, info, warn, bad, or anything else for neutral
(Color, Color) toneColors(String tone) => switch (tone) {
      'good' => (Palette.good, Palette.goodSoft),
      'info' => (Palette.info, Palette.infoSoft),
      'warn' => (Palette.warn, Palette.warnSoft),
      'bad' => (Palette.bad, Palette.badSoft),
      _ => (Palette.mute, Palette.muteSoft),
    };

/// The same tones as TONES in frontend/assets/js/ui.js
String toneOf(String status) => _good.contains(status) ? 'good' : _info.contains(status) ? 'info' : _warn.contains(status) ? 'warn' : _bad.contains(status) ? 'bad' : 'mute';
