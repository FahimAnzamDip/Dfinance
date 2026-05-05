import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ─── Dark Glassmorphism Palette ────────────────────────────────────────────

  // Backgrounds
  static const Color background = Color(0xFF0A0E1A);
  static const Color backgroundLight = Color(0xFF0F1328);
  static const Color scaffoldDark = Color(0xFF060A14);

  // Glass surfaces
  static const Color surface = Color(0x12FFFFFF);        // white 7%
  static const Color surfaceLight = Color(0x1AFFFFFF);   // white 10%
  static const Color surfaceMedium = Color(0x26FFFFFF);  // white 15%

  // Primary accent — cyan-teal
  static const Color primary = Color(0xFF00D4AA);
  static const Color primaryDark = Color(0xFF0EA5E9);
  static const Color primaryGlow = Color(0x3300D4AA);    // 20% glow

  // Semantic colors
  static const Color income = Color(0xFF34D399);
  static const Color expense = Color(0xFFF43F5E);
  static const Color warning = Color(0xFFFBBF24);
  static const Color transfer = Color(0xFFA78BFA);

  // Text
  static const Color textPrimary = Color(0xF2FFFFFF);    // white 95%
  static const Color textSecondary = Color(0x8CFFFFFF);  // white 55%
  static const Color textMuted = Color(0x4DFFFFFF);      // white 30%

  // Borders
  static const Color border = Color(0x1AFFFFFF);         // white 10%
  static const Color borderLight = Color(0x0DFFFFFF);    // white 5%

  // Bill statuses
  static const Color paid = Color(0xFF34D399);
  static const Color overdue = Color(0xFFF43F5E);
  static const Color dueToday = Color(0xFFFBBF24);
  static const Color upcoming = Color(0xFF00D4AA);

  // Chart colors
  static const Color chartTeal = Color(0xFF0D9488);
  static const Color chartBlue = Color(0xFF38BDF8);
  static const Color chartAmber = Color(0xFFFBBF24);
  static const Color chartGray = Color(0x4DFFFFFF);

  // ─── Gradients ─────────────────────────────────────────────────────────────

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF00D4AA), Color(0xFF0EA5E9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFF0A0E1A), Color(0xFF0F1328), Color(0xFF0A0E1A)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient cardGlow = LinearGradient(
    colors: [Color(0x1A00D4AA), Color(0x0D0EA5E9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ─── Glass Decoration Helpers ──────────────────────────────────────────────

  static BoxDecoration glassDecoration({
    double radius = 16,
    Color? color,
    Border? border,
  }) {
    return BoxDecoration(
      color: color ?? surface,
      borderRadius: BorderRadius.circular(radius),
      border: border ?? Border.all(color: AppColors.border),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.25),
          blurRadius: 20,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}
