import 'package:go_router/go_router.dart';

import '../../features/auth/screens/sign_in_screen.dart';
import '../../features/big_story/screens/completion_screen.dart';
import '../../features/big_story/screens/quiz_screen.dart';
import '../../features/big_story/screens/story_reader_screen.dart';
import '../../features/discipline/screens/chapter_reader_screen.dart';
import '../../features/gamification/screens/home_screen.dart';
import '../../features/gamification/screens/profile_screen.dart';
import '../../features/onboarding/screens/commitment_onboarding_screen.dart';
import '../../features/onboarding/screens/sabbath_onboarding_screen.dart';
import '../../features/onboarding/screens/welcome_onboarding_screen.dart';
import '../../features/settings/screens/settings_screen.dart';

/// Navigation flow (Big Story):
/// home --push--> story/:id --push--> quiz/:id --go--> completion/:id
///   completion --go--> home  |  completion --go--> story/:nextId
///
/// Onboarding:
/// welcome --push--> commitment --push--> sabbath --go--> home
final appRouter = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      redirect: (context, state) => '/home',
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/story/:id',
      builder: (context, state) => const StoryReaderScreen(),
    ),
    GoRoute(
      path: '/quiz/:id',
      builder: (context, state) => const QuizScreen(),
    ),
    GoRoute(
      path: '/completion/:id',
      builder: (context, state) => const CompletionScreen(),
    ),
    GoRoute(
      path: '/chapter/:book/:chapter',
      builder: (context, state) => const ChapterReaderScreen(),
    ),
    GoRoute(
      path: '/sign-in',
      builder: (context, state) => const SignInScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/onboarding/welcome',
      builder: (context, state) => const WelcomeOnboardingScreen(),
    ),
    GoRoute(
      path: '/onboarding/commitment',
      builder: (context, state) => const CommitmentOnboardingScreen(),
    ),
    GoRoute(
      path: '/onboarding/sabbath',
      builder: (context, state) => const SabbathOnboardingScreen(),
    ),
  ],
);
