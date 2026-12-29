import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/services/local_store_service.dart';
import '../../onboarding/providers/onboarding_provider.dart';

/// Signs an onboarded reader in as a guest: right after onboarding, and at each
/// later launch. Fire-and-forget: nothing waits for it or shows its result, and
/// a failure is tried again at the next launch.
///
/// Never while this browser holds an account's progress. Firebase can drop a
/// Google reader at launch, and a guest would then take over their progress.
final guestSignInProvider = Provider<void>((ref) {
  if (!ref.watch(onboardingProvider)) return;
  if (ref.read(localStoreServiceProvider).readSyncState() != null) return;
  unawaited(ref.read(authServiceProvider).ensureGuest());
});
