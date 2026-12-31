import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/local_store_service.dart';
import '../../../core/services/settings_write_queue.dart';
import '../../auth/providers/account_status_provider.dart';
import 'milestone_card_provider.dart';

/// The milestone whose card asks a guest to save their progress.
const _milestone = 7;

/// Whether the open milestone card offers a guest to sign in (KIN-196). Once
/// only: a later 7-day streak has the card without it.
class SaveProgressOfferNotifier extends Notifier<bool> {
  /// Whether the open card is the one that offers it. Kept here because it is
  /// saved as offered while that card is still up.
  bool _isOffering = false;

  @override
  bool build() {
    if (ref.watch(milestoneCardProvider) != _milestone) {
      return _isOffering = false;
    }
    // Null while sign-in is turned off.
    if (ref.watch(accountStatusProvider) is! GuestAccount) return false;
    if (_isOffering) return true;
    if (ref
        .read(localStoreServiceProvider)
        .readSettings()
        .saveProgressOffered) {
      return false;
    }
    unawaited(_saveOffered(ref.read(settingsWriteQueueProvider)));
    return _isOffering = true;
  }

  static Future<void> _saveOffered(SettingsWriteQueue queue) async {
    try {
      await queue.write((latest) => latest.copyWith(saveProgressOffered: true));
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
    }
  }
}

final saveProgressOfferProvider =
    NotifierProvider<SaveProgressOfferNotifier, bool>(
      SaveProgressOfferNotifier.new,
    );
