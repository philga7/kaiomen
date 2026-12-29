import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Changes to the reader's progress that are still being saved.
///
/// A provider shows a new value once its save is done. Anything else that
/// writes progress waits for [idle] first, or that value would replace it.
class PendingSaves {
  int _count = 0;
  Completer<void>? _idle;

  /// Runs [save] and counts it until it ends. It covers everything from reading
  /// the old value to showing the new one.
  Future<T> track<T>(Future<T> Function() save) async {
    _count++;
    try {
      return await save();
    } finally {
      if (--_count == 0) {
        _idle?.complete();
        _idle = null;
      }
    }
  }

  bool get any => _count > 0;

  /// Completes when nothing is being saved. Check [any] again after it: a new
  /// save can start before the waiting code runs.
  Future<void> get idle =>
      any ? (_idle ??= Completer<void>()).future : Future.value();
}

final pendingSavesProvider = Provider<PendingSaves>((ref) => PendingSaves());
