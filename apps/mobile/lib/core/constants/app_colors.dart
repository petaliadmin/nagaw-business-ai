import 'package:flutter/material.dart';

/// Nagaw Business AI - Design System Colors
/// Based on financial dashboard dark theme from UI/UX Pro Max
/// Primary: Electric Blue #2563EB | Background: Dark Navy #0F172A
abstract class AppColors {
  // ── Primary Brand ─────────────────────────────────────────────────────────
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryLight = Color(0xFF3B82F6);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // ── Dark Mode Surfaces ─────────────────────────────────────────────────────
  static const Color backgroundDark = Color(0xFF0F172A);
  static const Color surfaceDark = Color(0xFF1E293B);
  static const Color cardDark = Color(0xFF1E293B);
  static const Color elevatedDark = Color(0xFF263448);

  // ── Light Mode Surfaces ────────────────────────────────────────────────────
  static const Color backgroundLight = Color(0xFFF8FAFC);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFFFFFFF);

  // ── Text Colors ────────────────────────────────────────────────────────────
  static const Color textPrimaryDark = Color(0xFFF1F5F9);
  static const Color textSecondaryDark = Color(0xFF94A3B8);
  static const Color textMutedDark = Color(0xFF64748B);

  static const Color textPrimaryLight = Color(0xFF1E293B);
  static const Color textSecondaryLight = Color(0xFF475569);
  static const Color textMutedLight = Color(0xFF94A3B8);

  // ── Semantic Colors ────────────────────────────────────────────────────────
  static const Color success = Color(0xFF10B981);    // Green - paid/success
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFF59E0B);    // Amber - pending
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFEF4444);      // Red - error/overdue
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF0EA5E9);       // Sky - info

  // ── Border Colors ──────────────────────────────────────────────────────────
  static const Color borderDark = Color(0xFF334155);
  static const Color borderLight = Color(0xFFE2E8F0);

  // ── Chat Bubble Colors ─────────────────────────────────────────────────────
  static const Color userBubble = Color(0xFF2563EB);
  static const Color aiBubbleDark = Color(0xFF1E293B);
  static const Color aiBubbleLight = Color(0xFFF1F5F9);

  // ── Status Badge Colors ────────────────────────────────────────────────────
  static const Color statusPaid = Color(0xFF10B981);
  static const Color statusPending = Color(0xFFF59E0B);
  static const Color statusDraft = Color(0xFF64748B);
  static const Color statusOverdue = Color(0xFFEF4444);
  static const Color statusSent = Color(0xFF0EA5E9);

  // ── Gradient ───────────────────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // ── Shadow ─────────────────────────────────────────────────────────────────
  static List<BoxShadow> cardShadowDark = [
    BoxShadow(
      color: const Color(0xFF2563EB).withOpacity(0.08),
      blurRadius: 20,
      offset: const Offset(0, 4),
    ),
    BoxShadow(
      color: Colors.black.withOpacity(0.3),
      blurRadius: 10,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> cardShadowLight = [
    BoxShadow(
      color: const Color(0xFF2563EB).withOpacity(0.06),
      blurRadius: 20,
      offset: const Offset(0, 4),
    ),
    BoxShadow(
      color: Colors.black.withOpacity(0.06),
      blurRadius: 10,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> buttonShadow = [
    BoxShadow(
      color: const Color(0xFF2563EB).withOpacity(0.4),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];
}
