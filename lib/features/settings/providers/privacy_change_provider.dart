import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_flags.dart';
import '../../../core/services/local_store_service.dart';
import '../../../core/services/settings_write_queue.dart';

/// Whether the reader saw the privacy page's old words and hasn't been told
/// that they changed (KIN-196).
class PrivacyChangeNotifier extends Notifier<bool> {
  @override
  bool build() {
    final settings = ref.watch(localStoreServiceProvider).readSettings();
    return settings.privacyNoticeSeen && !settings.privacyChangeSeen;
  }

  /// For good, once the reader closes the line or follows it. It goes at once:
  /// if the save fails, the error is reported and it is back at the next
  /// launch.
  Future<void> dismiss() async {
    state = false;
    try {
      await ref
          .read(settingsWriteQueueProvider)
          .write((latest) => latest.copyWith(privacyChangeSeen: true));
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
    }
  }
}

final privacyChangeProvider = NotifierProvider<PrivacyChangeNotifier, bool>(
  PrivacyChangeNotifier.new,
);

/// The change is that readers can sign in, so there is none while they can't.
final showPrivacyChangeProvider = Provider<bool>(
  (ref) => ref.watch(signInEnabledProvider) && ref.watch(privacyChangeProvider),
);
