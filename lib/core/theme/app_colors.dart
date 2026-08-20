import 'package:flutter/material.dart';

/// AppColors mapping directly to design.md color tokens.
class AppColors {
  AppColors._();

  // Brand Palette
  static const Color primary = Color(0xFF001B50);
  static const Color ordersHeader = Color(0xFF0A1F44);
  static const Color primaryHover = Color(0xFF00143D);
  static const Color primaryLight = Color(0xFFEAF1FF);
  static const Color secondary = Color(0xFF0EA5E9);
  static const Color secondaryLight = Color(0xFFE0F2FE);
  static const Color accent = Color(0xFFF59E0B);
  static const Color accentLight = Color(0xFFFEF3C7);

  // Status Tokens (Bg Tint + Text/Icon Foreground Pair)
  static const Color statusPendingBg = Color(0xFFFFF3E0);
  static const Color statusPendingForeground = Color(0xFFF5A623);

  static const Color statusConfirmedBg = Color(0xFFE3F2FD);
  static const Color statusConfirmedForeground = Color(0xFF2D6CDF);

  static const Color statusOnTheWayBg = Color(0xFFF3E8FF);
  static const Color statusOnTheWayForeground = Color(0xFF9B59F6);

  static const Color statusDeliveredBg = Color(0xFFE8F8F0);
  static const Color statusDeliveredForeground = Color(0xFF2ECC71);

  static const Color statusCancelledBg = Color(0xFFFDECEA);
  static const Color statusCancelledForeground = Color(0xFFE74C3C);

  static const Color statusProcessingBg = Color(0xFFF3E8FF);
  static const Color statusProcessingForeground = Color(0xFF9333EA);

  static const Color statusPackedBg = Color(0xFFE0E7FF);
  static const Color statusPackedForeground = Color(0xFF4F46E5);
  static const Color statusShippedBg = Color(0xFFCFFAFE);
  static const Color statusShippedForeground = Color(0xFF0891B2);
  static const Color statusOutForDeliveryBg = Color(0xFFCCFBF1);
  static const Color statusOutForDeliveryForeground = Color(0xFF0F766E);
  static const Color statusReturnedBg = Color(0xFFFFEDD5);
  static const Color statusReturnedForeground = Color(0xFFEA580C);
  static const Color statusRefundedBg = Color(0xFFF1F5F9);
  static const Color statusRefundedForeground = Color(0xFF64748B);
  static const Color statusChargebackBg = Color(0xFFFCE7F3);
  static const Color statusChargebackForeground = Color(0xFFBE185D);

  // Payment Status Tokens
  static const Color payPaidBg = Color(0xFFD1FAE5);
  static const Color payPaidForeground = Color(0xFF059669);

  static const Color payPartialBg = Color(0xFFFEF3C7);
  static const Color payPartialForeground = Color(0xFFD97706);

  static const Color payPendingBg = Color(0xFFFFEDD5);
  static const Color payPendingForeground = Color(0xFFEA580C);

  static const Color payFailedBg = Color(0xFFFEE2E2);
  static const Color payFailedForeground = Color(0xFFDC2626);

  static const Color payCancelledBg = Color(0xFFF3F4F6);
  static const Color payCancelledForeground = Color(0xFF6B7280);

  static const Color payRefundedBg = Color(0xFFE0E7FF);
  static const Color payRefundedForeground = Color(0xFF4F46E5);

  // Payment Method Tokens
  static const Color methodCashBg = Color(0xFFF3F4F6);
  static const Color methodCashForeground = Color(0xFF374151);

  static const Color methodPrepaidBg = Color(0xFFEEF2FF);
  static const Color methodPrepaidForeground = primary;

  // Neutral Scale & Backgrounds
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSecondary = Color(0xFFF1F5F9);
  static const Color orderControlFill = Color(0xFFF3F4F6);
  static const Color orderIconLavender = Color(0xFFEDE9FE);
  static const Color orderLabel = Color(0xFF6B7280);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderFocus = Color(0xFF001B50);
  static const Color guestIndicator = Color(0xFFE11D48);
}
