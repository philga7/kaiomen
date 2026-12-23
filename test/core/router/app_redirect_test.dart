import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/router/app_router.dart';

String? _redirect(
  String location, {
  required bool onboardingComplete,
  bool signInEnabled = true,
}) => appRedirect(
  Uri.parse(location),
  onboardingComplete: onboardingComplete,
  signInEnabled: signInEnabled,
);

void main() {
  group('appRedirect before onboarding', () {
    for (final (location, expected) in <(String, String)>[
      ('/', '/onboarding/welcome'),
      ('/home', '/onboarding/welcome'),
      ('/chapter/mark/5', '/onboarding/welcome?from=%2Fchapter%2Fmark%2F5'),
      ('/profile/settings', '/onboarding/welcome?from=%2Fprofile%2Fsettings'),
      (
        '/chapter/mark/5?verse=3',
        '/onboarding/welcome?from=%2Fchapter%2Fmark%2F5%3Fverse%3D3',
      ),
      ('/story/1', '/onboarding/welcome?from=%2Fstory%2F1'),
      ('/discipline', '/onboarding/welcome?from=%2Fdiscipline'),
      ('/privacy-policy', '/onboarding/welcome?from=%2Fprivacy-policy'),
      ('/does-not-exist', '/onboarding/welcome?from=%2Fdoes-not-exist'),
    ]) {
      test('$location -> $expected', () {
        expect(_redirect(location, onboardingComplete: false), expected);
      });
    }

    for (final location in [
      '/sign-in',
      '/sign-in?from=%2Fprofile',
      '/onboarding/welcome',
      '/onboarding/commitment?from=%2Fprofile',
      '/onboarding/sabbath',
      '/privacy',
      '/privacy/',
      '/privacy?from=%2Fprofile',
    ]) {
      test('$location is left alone', () {
        expect(_redirect(location, onboardingComplete: false), isNull);
      });
    }
  });

  group('appRedirect after onboarding', () {
    for (final location in [
      '/onboarding/welcome',
      '/onboarding/commitment?from=%2Fprofile',
      '/onboarding/sabbath',
    ]) {
      test('$location -> /home', () {
        expect(_redirect(location, onboardingComplete: true), '/home');
      });
    }

    for (final location in [
      '/',
      '/home',
      '/profile',
      '/chapter/mark/5',
      '/story/1',
      '/sign-in',
      '/privacy',
      '/privacy?from=%2Fprofile',
    ]) {
      test('$location is left alone', () {
        expect(_redirect(location, onboardingComplete: true), isNull);
      });
    }
  });

  group('appRedirect with sign-in disabled', () {
    for (final location in ['/sign-in', '/sign-in?from=%2Fprofile']) {
      test('$location -> Welcome before onboarding', () {
        expect(
          _redirect(location, onboardingComplete: false, signInEnabled: false),
          '/onboarding/welcome',
        );
      });

      test('$location -> /home after onboarding', () {
        expect(
          _redirect(location, onboardingComplete: true, signInEnabled: false),
          '/home',
        );
      });
    }
  });
}
