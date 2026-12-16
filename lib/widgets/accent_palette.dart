import 'package:flutter/material.dart';

import '../models/workout_models.dart';

class AppColors {
  static const Color background = Color(0xFF09090B);
  static const Color card = Color(0xFF18181B);
  static const Color cardSubtle = Color(0xFF121215);
  static const Color border = Color(0xFF27272A);
  static const Color borderStrong = Color(0xFF3F3F46);
  static const Color textPrimary = Color(0xFFF4F4F5);
  static const Color textSecondary = Color(0xFFA1A1AA);
  static const Color textMuted = Color(0xFF71717A);
  static const Color danger = Color(0xFFEF4444);
}

class AccentPalette {
  const AccentPalette({
    required this.theme,
    required this.primary,
    required this.light,
  });

  final AccentTheme theme;
  final Color primary;
  final Color light;

  Color get onPrimary => AppColors.background;
  Color get softBg => primary.withValues(alpha: 0.14);
  Color get softBorder => primary.withValues(alpha: 0.38);
  Color get tipBg => primary.withValues(alpha: 0.12);

  static AccentPalette fromTheme(AccentTheme accent) {
    switch (accent) {
      case AccentTheme.emerald:
        return const AccentPalette(
          theme: AccentTheme.emerald,
          primary: Color(0xFF10B981),
          light: Color(0xFF6EE7B7),
        );
      case AccentTheme.rose:
        return const AccentPalette(
          theme: AccentTheme.rose,
          primary: Color(0xFFF43F5E),
          light: Color(0xFFFDA4AF),
        );
      case AccentTheme.sky:
        return const AccentPalette(
          theme: AccentTheme.sky,
          primary: Color(0xFF0EA5E9),
          light: Color(0xFF7DD3FC),
        );
      case AccentTheme.amber:
        return const AccentPalette(
          theme: AccentTheme.amber,
          primary: Color(0xFFF59E0B),
          light: Color(0xFFFCD34D),
        );
    }
  }
}

String formatWeight(double weightKg) {
  if (weightKg % 1 == 0) {
    return weightKg.toInt().toString();
  }
  final fixed = weightKg.toStringAsFixed(2);
  return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
}

String formatIsoDateTime(String iso) {
  final parsed = DateTime.tryParse(iso);
  if (parsed == null) return iso;
  final local = parsed.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  final year = local.year.toString();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$day/$month/$year • $hour:$minute';
}
