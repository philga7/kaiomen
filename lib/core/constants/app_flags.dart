import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract final class AppFlags {
  /// On since KIN-196. Turning it off hides every way to sign in.
  static const bool signInEnabled = true;
}

/// Whether sign-in entry points are shown. Overridden in tests.
final signInEnabledProvider = Provider<bool>((ref) => AppFlags.signInEnabled);
