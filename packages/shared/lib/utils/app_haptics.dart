import 'package:flutter/services.dart';

/// Pembantu umpan balik haptik ringan agar interaksi mobile terasa responsif.
abstract final class AppHaptics {
  static void selection() {
    HapticFeedback.selectionClick();
  }

  static void light() {
    HapticFeedback.lightImpact();
  }

  static void medium() {
    HapticFeedback.mediumImpact();
  }

  static void heavy() {
    HapticFeedback.heavyImpact();
  }
}
