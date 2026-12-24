import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Completes when Firebase has started. On web it may never complete when the
/// scripts can't load, so every caller needs a timeout.
/// The default is a failed start; `ignore` keeps it from being an uncaught
/// error when it is read before anyone awaits it.
final firebaseReadyProvider = Provider<Future<void>>(
  (ref) => Future<void>.error(StateError('Firebase was not started'))..ignore(),
);
