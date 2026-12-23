import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Completes when Firebase has started. On web it may never complete when the
/// scripts can't load, so every caller needs a timeout.
final firebaseReadyProvider = Provider<Future<void>>(
  (ref) => Future.error(StateError('Firebase was not started')),
);
