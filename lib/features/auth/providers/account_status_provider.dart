import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_flags.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/local_store_service.dart';
import '../../sync/models/sync_state.dart';

/// Who the account section in Settings is for.
sealed class AccountStatus {
  const AccountStatus();
}

class SignedInAccount extends AccountStatus {
  const SignedInAccount({required this.uid, this.email});

  final String uid;
  final String? email;
}

class GuestAccount extends AccountStatus {
  const GuestAccount();
}

/// Firebase dropped a Google reader. Their progress is still on this device.
class DroppedAccount extends AccountStatus {
  const DroppedAccount();
}

/// Nobody is signed in, but clearing this browser stopped halfway. What is left
/// can't be saved to any account, so only finishing the sign-out helps.
class HalfClearedAccount extends AccountStatus {
  const HalfClearedAccount();
}

/// Null when there is nothing to show: sign-in is turned off, or this browser
/// holds an account's progress and Firebase hasn't said yet who is signed in.
final accountStatusProvider = Provider<AccountStatus?>((ref) {
  if (!ref.watch(signInEnabledProvider)) return null;
  final auth = ref.watch(authUserProvider);
  final user = auth.value;
  if (user != null) {
    return user.isGuest
        ? const GuestAccount()
        : SignedInAccount(uid: user.uid, email: user.email);
  }
  final owner = ref.watch(localStoreServiceProvider).readSyncState()?.uid;
  if (owner == null) return const GuestAccount();
  if (!auth.hasValue) return null;
  return owner == SyncState.clearing.uid
      ? const HalfClearedAccount()
      : const DroppedAccount();
});
