import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Completes when Firebase has started. On web it may never complete when the
/// scripts can't load, so every caller needs a timeout.
/// The default is a failed start; `ignore` keeps it from being an uncaught
/// error when it is read before anyone awaits it.
final firebaseReadyProvider = Provider<Future<void>>(
  (ref) => Future<void>.error(StateError('Firebase was not started'))..ignore(),
);

/// What to log about a failed Firebase call. Never the message, which can hold
/// request details.
String firebaseErrorCode(Object error) => switch (error) {
  FirebaseException(:final code) => code,
  TimeoutException() => 'timeout',
  _ => 'unknown',
};
