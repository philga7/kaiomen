/// Ledger spacing scale (KIN-168). Use these instead of ad-hoc padding.
abstract final class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
}

/// Ledger corner radii (KIN-168).
abstract final class AppRadius {
  AppRadius._();

  /// Mono chips and tags.
  static const double chip = 4;

  /// Buttons, inputs and other controls.
  static const double control = 6;

  /// Rows and blocks nested inside a panel.
  static const double inner = 8;

  /// Cards and panels.
  static const double panel = 10;
}
