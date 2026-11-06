import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// AppTypography scale mapped directly from design.md (using Inter).
class AppTypography {
  AppTypography._();

  static const _fontFamilyFallback = ['SF Pro Display', 'sans-serif'];

  static TextStyle get h1 => GoogleFonts.inter(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 32 / 24,
    letterSpacing: -0.5,
    color: AppColors.textPrimary,
  ).copyWith(fontFamilyFallback: _fontFamilyFallback);

  static TextStyle get h2 => GoogleFonts.inter(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 26 / 20,
    letterSpacing: -0.3,
    color: AppColors.textPrimary,
  ).copyWith(fontFamilyFallback: _fontFamilyFallback);

  static TextStyle get h3 => GoogleFonts.inter(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 24 / 18,
    letterSpacing: -0.2,
    color: AppColors.textPrimary,
  ).copyWith(fontFamilyFallback: _fontFamilyFallback);

  static TextStyle get h4 => GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 22 / 16,
    letterSpacing: 0.0,
    color: AppColors.textPrimary,
  ).copyWith(fontFamilyFallback: _fontFamilyFallback);

  static TextStyle get bodyLarge => GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 24 / 16,
    letterSpacing: 0.0,
    color: AppColors.textPrimary,
  ).copyWith(fontFamilyFallback: _fontFamilyFallback);

  static TextStyle get bodyMedium => GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 20 / 14,
    letterSpacing: 0.0,
    color: AppColors.textPrimary,
  ).copyWith(fontFamilyFallback: _fontFamilyFallback);

  static TextStyle get bodySmall => GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 16 / 12,
    letterSpacing: 0.0,
    color: AppColors.textSecondary,
  ).copyWith(fontFamilyFallback: _fontFamilyFallback);

  static TextStyle get caption => GoogleFonts.inter(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 14 / 11,
    letterSpacing: 0.2,
    color: AppColors.textSecondary,
  ).copyWith(fontFamilyFallback: _fontFamilyFallback);

  static TextStyle get button => GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 18 / 14,
    letterSpacing: 0.1,
    color: Colors.white,
  ).copyWith(fontFamilyFallback: _fontFamilyFallback);

  static TextStyle get priceMain => GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 20 / 16,
    color: AppColors.textPrimary,
  ).copyWith(fontFamilyFallback: _fontFamilyFallback);

  static TextStyle get priceMRP => GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 16 / 12,
    decoration: TextDecoration.lineThrough,
    color: AppColors.textMuted,
  ).copyWith(fontFamilyFallback: _fontFamilyFallback);

  static TextStyle get pillLabel => GoogleFonts.inter(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 14 / 11,
    letterSpacing: 0.1,
  ).copyWith(fontFamilyFallback: _fontFamilyFallback);

  static TextStyle get benefitLabel => GoogleFonts.inter(
    fontSize: 10,
    fontWeight: FontWeight.w700,
    height: 14 / 10,
    color: AppColors.surface,
  ).copyWith(fontFamilyFallback: _fontFamilyFallback);
}
