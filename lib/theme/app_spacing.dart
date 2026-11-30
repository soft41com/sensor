import 'package:flutter/material.dart';

/// 4 dp Tailwind-inspired spacing scale and layout constants.
abstract final class AppSpacing {
  static const double s1 = 4.0;
  static const double s2 = 8.0;
  static const double s3 = 12.0;
  static const double s4 = 16.0;
  static const double s6 = 24.0;
  static const double s8 = 32.0;

  // Semantic layout tokens
  static const double screenPadding = s4; // p-4 (16 dp)
  static const double cardGap = s3; // gap-3 (12 dp)
  static const double cardPadding = s4; // p-4 (16 dp)
  static const double sectionGap = s4; // 16 dp
  static const double borderWidth = 1.0;
  static const double minTouchTarget = 48.0;
  static const double iconSm = 16.0;
  static const double iconMd = 20.0;
  static const double iconLg = 24.0;
  static const double navBarHeight = 72.0;
  static const double chartHeight = 148.0;
  static const double miniChartHeight = 128.0;
  static const double tabSlideDistance = s3; // 12 dp (8-16 dp)
  static const double maxContentWidth = 640.0;

  static const EdgeInsets screenInsets = EdgeInsets.all(screenPadding);
  static const EdgeInsets cardInsets = EdgeInsets.all(cardPadding);
  static const EdgeInsets badgeInsets = EdgeInsets.symmetric(
    horizontal: s3,
    vertical: s1 + 2,
  );
  static const EdgeInsets buttonInsets = EdgeInsets.symmetric(
    horizontal: s4,
    vertical: s3,
  );
}
