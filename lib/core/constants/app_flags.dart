import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract final class AppFlags {
  /// Sign-in is hidden until real auth lands (KIN-24 to KIN-27 flip this).
  static const bool signInEnabled = false;
}

/// Whether sign-in entry points are shown. Overridden in tests.
final signInEnabledProvider = Provider<bool>((ref) => AppFlags.signInEnabled);
