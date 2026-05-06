import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Nagaw Typography System
/// Headings: Poppins (bold, premium feel for business)
/// Body: Inter (readable, clean for data)
/// Scale follows 8px grid: 12 / 14 / 16 / 18 / 20 / 24 / 28 / 32 / 40
abstract class AppTypography {
  // ── Font Families ──────────────────────────────────────────────────────────
  static TextStyle get _poppinsBase => GoogleFonts.poppins();
  static TextStyle get _interBase => GoogleFonts.inter();

  // ── Display / Hero ─────────────────────────────────────────────────────────
  static TextStyle displayLarge({Color? color}) => _poppinsBase.copyWith(
        fontSize: 40,
        fontWeight: FontWeight.w700,
        height: 1.1,
        letterSpacing: -1.0,
        color: color,
      );

  static TextStyle displayMedium({Color? color}) => _poppinsBase.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.5,
        color: color,
      );

  // ── Headings ───────────────────────────────────────────────────────────────
  static TextStyle h1({Color? color}) => _poppinsBase.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.5,
        color: color,
      );

  static TextStyle h2({Color? color}) => _poppinsBase.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.25,
        letterSpacing: -0.3,
        color: color,
      );

  static TextStyle h3({Color? color}) => _poppinsBase.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.3,
        letterSpacing: -0.2,
        color: color,
      );

  static TextStyle h4({Color? color}) => _poppinsBase.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: color,
      );

  // ── Body Text ──────────────────────────────────────────────────────────────
  static TextStyle bodyLarge({Color? color}) => _interBase.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: color,
      );

  static TextStyle bodyMedium({Color? color}) => _interBase.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: color,
      );

  static TextStyle bodySmall({Color? color}) => _interBase.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: color,
      );

  // ── Labels ─────────────────────────────────────────────────────────────────
  static TextStyle labelLarge({Color? color}) => _interBase.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.4,
        letterSpacing: 0.1,
        color: color,
      );

  static TextStyle labelMedium({Color? color}) => _interBase.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.4,
        letterSpacing: 0.5,
        color: color,
      );

  static TextStyle labelSmall({Color? color}) => _interBase.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 1.4,
        letterSpacing: 1.0,
        color: color,
      );

  // ── Amount / Data (monospace feel with Inter) ──────────────────────────────
  static TextStyle amountLarge({Color? color}) => _poppinsBase.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.5,
        color: color ?? AppColors.primary,
      );

  static TextStyle amountMedium({Color? color}) => _poppinsBase.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: color,
      );

  static TextStyle amountSmall({Color? color}) => _interBase.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.4,
        color: color,
      );

  // ── Button Text ────────────────────────────────────────────────────────────
  static TextStyle button({Color? color}) => _interBase.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.25,
        letterSpacing: 0.2,
        color: color ?? Colors.white,
      );

  static TextStyle buttonSmall({Color? color}) => _interBase.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.25,
        letterSpacing: 0.1,
        color: color ?? Colors.white,
      );

  // ── Caption / Helper ───────────────────────────────────────────────────────
  static TextStyle caption({Color? color}) => _interBase.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: color,
      );

  // ── Chat ───────────────────────────────────────────────────────────────────
  static TextStyle messageText({Color? color}) => _interBase.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: color,
      );

  static TextStyle messageTime({Color? color}) => _interBase.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        height: 1.3,
        color: color,
      );

  // ── Overline ───────────────────────────────────────────────────────────────
  static TextStyle overline({Color? color}) => _interBase.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 1.4,
        letterSpacing: 1.5,
        color: color,
      );
}
