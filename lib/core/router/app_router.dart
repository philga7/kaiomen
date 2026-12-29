import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/screens/sign_in_screen.dart';
import '../../features/big_story/screens/completion_screen.dart';
import '../../features/big_story/screens/quiz_screen.dart';
import '../../features/big_story/screens/stories_screen.dart';
import '../../features/big_story/screens/story_reader_screen.dart';
import '../../features/discipline/providers/discipline_provider.dart';
import '../../features/discipline/screens/chapter_reader_screen.dart';
import '../../features/gamification/screens/home_screen.dart';
import '../../features/gamification/screens/profile_screen.dart';
import '../../features/onboarding/providers/onboarding_provider.dart';
import '../../features/onboarding/screens/commitment_onboarding_screen.dart';
import '../../features/onboarding/screens/sabbath_onboarding_screen.dart';
import '../../features/onboarding/screens/welcome_onboarding_screen.dart';
import '../../features/settings/screens/privacy_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../shared/widgets/app_shell.dart';
import '../constants/app_flags.dart';

const _welcomeLocation = '/onboarding/welcome';
const _homeLocation = '/home';
const _disciplineBranchIndex = 1;
const _profileBranchIndex = 2;

/// Profile stays highlighted on `/profile` and `/profile/settings`, including
/// when Settings was pushed over another branch.
int shellHighlightIndex({required String path, required int branchIndex}) {
  if (path == '/profile' || path.startsWith('/profile/')) {
    return _profileBranchIndex;
  }
  return branchIndex;
}

bool _isUnder(String path, String prefix) =>
    path == prefix || path.startsWith('$prefix/');

/// Top-level gate. Before onboarding, everything outside `/onboarding/*` and
/// `/sign-in` goes to Welcome carrying the original location (path + query)
/// as `from`; `/` and `/home` carry none. After onboarding, `/onboarding/*`
/// goes to `/home`. While [signInEnabled] is false, `/sign-in` goes to Welcome
/// before onboarding and to `/home` after. `/privacy` is open to everyone.
/// Returns null to leave [location] alone.
String? appRedirect(
  Uri location, {
  required bool onboardingComplete,
  bool signInEnabled = AppFlags.signInEnabled,
}) {
  final path = location.path;
  if (_isUnder(path, '/privacy')) return null;
  if (!signInEnabled && _isUnder(path, '/sign-in')) {
    return onboardingComplete ? _homeLocation : _welcomeLocation;
  }
  final inOnboarding = _isUnder(path, '/onboarding');
  if (onboardingComplete) return inOnboarding ? _homeLocation : null;
  if (inOnboarding || _isUnder(path, '/sign-in')) return null;
  if (path == '/' || path == _homeLocation) return _welcomeLocation;
  final from = location.hasQuery ? '$path?${location.query}' : path;
  return onboardingStepLocation(_welcomeLocation, from);
}

/// Navigation flow (Big Story):
/// home --push--> story/:id --push--> quiz/:id --go--> completion/:id
///   completion --go--> home
/// home --push--> stories --push--> story/:id
///
/// Onboarding:
/// welcome --push--> commitment --push--> sabbath --go--> home
///
/// Privacy is pushed from welcome or settings, or opened by its address.
///
/// Tabs (home, discipline, profile) live in a [StatefulShellRoute] so each
/// keeps its own stack; everything else is full-screen on the root navigator.
final routerProvider = Provider<GoRouter>((ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  Future<String> currentChapterLocation() async {
    try {
      final chapter = await ref.read(disciplineCurrentChapterProvider.future);
      return '/chapter/${chapter.book}/${chapter.chapter}';
    } catch (_) {
      return _homeLocation;
    }
  }

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: _homeLocation,
    redirect: (context, state) => appRedirect(
      state.uri,
      onboardingComplete: ref.read(onboardingProvider),
      signInEnabled: ref.read(signInEnabledProvider),
    ),
    onException: (context, state, router) => router.go(_homeLocation),
    routes: [
      GoRoute(path: '/', redirect: (context, state) => _homeLocation),
      GoRoute(
        path: '/settings',
        redirect: (context, state) => '/profile/settings',
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(
          currentIndex: shellHighlightIndex(
            path: state.uri.path,
            branchIndex: shell.currentIndex,
          ),
          // Discipline always re-resolves from `/discipline` so it opens the
          // current chapter rather than a stale one restored from its stack.
          onDestinationSelected: (index) => shell.goBranch(
            index,
            initialLocation:
                index == _disciplineBranchIndex || index == shell.currentIndex,
          ),
          child: shell,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: _homeLocation,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            initialLocation: '/discipline',
            routes: [
              GoRoute(
                path: '/discipline',
                redirect: (context, state) => currentChapterLocation(),
              ),
              GoRoute(
                path: '/chapter/:book/:chapter',
                builder: (context, state) => const ChapterReaderScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) => const SettingsScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/stories',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const StoriesScreen(),
      ),
      GoRoute(
        path: '/story/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const StoryReaderScreen(),
      ),
      GoRoute(
        path: '/quiz/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const QuizScreen(),
      ),
      GoRoute(
        path: '/completion/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const CompletionScreen(),
      ),
      GoRoute(
        path: '/sign-in',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: '/privacy',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const PrivacyScreen(),
      ),
      GoRoute(
        path: '/onboarding/welcome',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const WelcomeOnboardingScreen(),
      ),
      GoRoute(
        path: '/onboarding/commitment',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const CommitmentOnboardingScreen(),
      ),
      GoRoute(
        path: '/onboarding/sabbath',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SabbathOnboardingScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
