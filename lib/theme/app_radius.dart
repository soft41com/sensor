import 'package:flutter/material.dart';

/// Tailwind-inspired corner radius tokens.
abstract final class AppRadius {
  static const double button = 12.0; // rounded-xl
  static const double card = 16.0; // rounded-2xl
  static const double pill = 999.0; // rounded-full

  static final BorderRadius buttonBorder = BorderRadius.circular(button);
  static final BorderRadius cardBorder = BorderRadius.circular(card);
  static final BorderRadius pillBorder = BorderRadius.circular(pill);
}
