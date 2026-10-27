import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/router/app_router.dart';

String? _redirect(String location, {required bool onboardingComplete}) =>
    appRedirect(Uri.parse(location), onboardingComplete: onboardingComplete);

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
    ]) {
      test('$location is left alone', () {
        expect(_redirect(location, onboardingComplete: true), isNull);
      });
    }
  });
}
