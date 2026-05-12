import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ── Brand Colors (same in both themes) ──
  static const Color primary = Color(0xFF4361EE);
  static const Color primaryLight = Color(0xFF6B84F3);
  static const Color accent = Color(0xFFFFA000);
  static const Color error = Color(0xFFEF4444);
  static const Color success = Color(0xFF22C55E);

  // ── Meal Colors ──
  static const Color lunchColor = Color(0xFFF59E0B);
  static const Color dinnerColor = Color(0xFF8B5CF6);
  static const Color presentColor = Color(0xFF22C55E);
  static const Color absentColor = Color(0xFF374151);

  // ── Dark Theme ──
  static const Color darkBackground = Color(0xFF0A0E1A);
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkCard = Color(0xFF1A2235);
  static const Color darkBorder = Color(0xFF1E2D45);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFF8B9AB4);
  static const Color darkDivider = Color(0xFF1E2D45);

  // ── Light Theme ──
  static const Color lightBackground = Color(0xFFF0F4FF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF64748B);
  static const Color lightDivider = Color(0xFFE2E8F0);
}