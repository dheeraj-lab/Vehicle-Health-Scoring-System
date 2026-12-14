import 'package:flutter/material.dart';

/// App design system color palette — Obsidian & Electric Cyan
/// Pure Matte Obsidian (#090B10) background
/// Elevated Charcoal (#11151E) surface / cards
/// Subtle Elevated Surface (#161B26) inputs & chips
/// Electric Cyan (#22D3EE) & Deep Sky (#0EA5E9) accents
/// Clean Emerald (#34D399), Refined Amber (#FBBF24), Crisp Rose (#F43F5E) semantics
class AppColors {
  static const Color primaryNavy = Color(0xFF11151E);
  static const Color primaryNavyDark = Color(0xFF090B10);
  static const Color secondaryTeal = Color(0xFF0EA5E9);
  static const Color accentMint = Color(0xFF22D3EE);
  static const Color cardBg = Color(0xFF11151E);
  static const Color cardBgLight = Color(0xFF161B26);

  static const Color warningAmber = Color(0xFFFBBF24);
  static const Color dangerCrimson = Color(0xFFF43F5E);
  static const Color successGreen = Color(0xFF34D399);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  static const Color dividerColor = Color(0xFF232A3B);
  static const Color divider = Color(0xFF232A3B); // alias
  static const Color darkBg = Color(0xFF090B10); // alias for primaryNavyDark
  static const Color cardBg2 = Color(0xFF11151E); // alias for cardBg
  static const Color navBarBg = Color(0xFF0D1017);
  static const Color gaugeTrack = Color(0xFF1C2230);

  /// Helper to get VHS score dynamic color
  static Color getScoreColor(double score) {
    if (score >= 80) {
      return accentMint;
    } else if (score >= 60) {
      return secondaryTeal;
    } else if (score >= 40) {
      return warningAmber;
    } else {
      return dangerCrimson;
    }
  }

  /// Helper to get classification badge color
  static Color getClassificationColor(String classification) {
    switch (classification.toLowerCase()) {
      case 'normal':
      case 'good':
      case 'excellent':
        return accentMint;
      case 'aggressive':
      case 'needs attention':
      case 'fair':
        return warningAmber;
      case 'risky':
      case 'critical':
        return dangerCrimson;
      default:
        return textSecondary;
    }
  }
}
