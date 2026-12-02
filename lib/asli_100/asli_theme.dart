import 'package:active_ecommerce_seller_app/app_theme.dart';
import 'package:flutter/material.dart';

/// Centralized color palette for all Asli 100% Seller screens.
class AsliStitch {
  static const Color primary = Color(0xFF0B2D48);
  static const Color primaryHover = Color(0xFF0D3453);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color secondary = Color(0xFF895100);
  static const Color neutral = Color(0xFFFBF9F5);
  static const Color accent = Color(0xFFD3DBE8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceDim = Color(0xFFF8FAFC);
  static const Color surfaceContainer = Color(0xFFF1F5F9);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderSubtle = Color(0xFFF1F5F9);
  static const Color error = Color(0xFFEF4444);
  static const Color success = Color(0xFF10B981);
}

/// Centralized font sizes for all Asli 100% Seller screens.
class AsliFontSize {
  static const double heroFigure = 38;
  static const double headline = 27;
  static const double statValue = 22;
  static const double appBarTitle = 22;
  static const double appBarCompact = 20;
  static const double modalTitle = 19;
  static const double sectionTitle = 17.5;
  static const double cardTitle = 16.5;
  static const double cardTitleCompact = 15.5;
  static const double button = 16;
  static const double bodyStrong = 15;
  static const double body = 14.5;
  static const double subtitle = 13.5;
  static const double badge = 13;
  static const double micro = 12.5;
}

/// Centralized font weights for all Asli 100% Seller screens.
class AsliFontWeight {
  static const FontWeight extraBold = FontWeight.w800;
  static const FontWeight bold = FontWeight.w700;
  static const FontWeight semiBold = FontWeight.w600;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight regular = FontWeight.w400;
}

/// Shared text styles built from [AsliStitch], [AsliFontSize], and [AsliFontWeight].
class AsliTextStyles {
  static TextStyle heroFigure({Color color = AsliStitch.onPrimary}) =>
      AppTheme.display(
        size: AsliFontSize.heroFigure,
        weight: AsliFontWeight.extraBold,
        color: color,
      );

  static TextStyle headline({Color color = AsliStitch.primary}) =>
      AppTheme.display(
        size: AsliFontSize.headline,
        weight: AsliFontWeight.extraBold,
        color: color,
      );

  static TextStyle appBarTitle({
    bool compact = false,
    Color color = AsliStitch.primary,
  }) =>
      AppTheme.display(
        size: compact ? AsliFontSize.appBarCompact : AsliFontSize.appBarTitle,
        weight: AsliFontWeight.extraBold,
        color: color,
      );

  static TextStyle modalTitle({Color color = AsliStitch.primary}) =>
      AppTheme.display(
        size: AsliFontSize.modalTitle,
        weight: AsliFontWeight.extraBold,
        color: color,
      );

  static TextStyle sectionTitle({Color color = AsliStitch.primary}) =>
      AppTheme.display(
        size: AsliFontSize.sectionTitle,
        weight: AsliFontWeight.extraBold,
        color: color,
      );

  static TextStyle cardTitle({
    double? size,
    FontWeight? weight,
    Color color = AsliStitch.primary,
  }) =>
      AppTheme.display(
        size: size ?? AsliFontSize.cardTitle,
        weight: weight ?? AsliFontWeight.extraBold,
        color: color,
      );

  static TextStyle cardTitleCompact({Color color = AsliStitch.primary}) =>
      AppTheme.display(
        size: AsliFontSize.cardTitleCompact,
        weight: AsliFontWeight.extraBold,
        color: color,
      );

  static TextStyle price({
    double? size,
    Color color = AsliStitch.primary,
  }) =>
      AppTheme.display(
        size: size ?? AsliFontSize.cardTitle,
        weight: AsliFontWeight.extraBold,
        color: color,
      );

  static TextStyle button({Color color = Colors.white}) => AppTheme.body(
        size: AsliFontSize.button,
        weight: AsliFontWeight.bold,
        color: color,
      );

  static TextStyle body({
    double? size,
    FontWeight? weight,
    Color color = AsliStitch.textPrimary,
  }) =>
      AppTheme.body(
        size: size ?? AsliFontSize.body,
        weight: weight ?? AsliFontWeight.semiBold,
        color: color,
      );

  static TextStyle subtitle({
    double? size,
    FontWeight? weight,
    Color color = AsliStitch.textSecondary,
  }) =>
      AppTheme.body(
        size: size ?? AsliFontSize.subtitle,
        weight: weight ?? AsliFontWeight.medium,
        color: color,
      );

  static TextStyle badge({
    double? size,
    FontWeight? weight,
    Color color = AsliStitch.primary,
  }) =>
      AppTheme.body(
        size: size ?? AsliFontSize.badge,
        weight: weight ?? AsliFontWeight.bold,
        color: color,
      );

  static TextStyle micro({
    FontWeight? weight,
    Color color = AsliStitch.textMuted,
  }) =>
      AppTheme.body(
        size: AsliFontSize.micro,
        weight: weight ?? AsliFontWeight.bold,
        color: color,
      );
}

