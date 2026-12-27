import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/analytics_service.dart';
import '../../onboarding/providers/onboarding_provider.dart';

/// Counts one Google sign-in the reader chose. Call it once each time one
/// succeeds.
///
/// Nothing may be counted before onboarding is saved, and a reader can sign in
/// from Welcome, so until then the count waits for it. The wait is on the
/// container: a provider nobody watches doesn't hear its own listeners.
final countGoogleSignInProvider = Provider<void Function()>((ref) {
  final container = ref.container;
  void send() =>
      container.read(analyticsServiceProvider).signIn(method: 'google');

  return () {
    if (container.read(onboardingProvider)) return send();
    late final ProviderSubscription<bool> waiting;
    waiting = container.listen(onboardingProvider, (_, complete) {
      if (!complete) return;
      waiting.close();
      send();
    });
  };
});
