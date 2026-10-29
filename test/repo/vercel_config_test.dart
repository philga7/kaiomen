import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('vercel.json', () {
    late Map<String, dynamic> config;

    setUpAll(() {
      config =
          jsonDecode(File('vercel.json').readAsStringSync())
              as Map<String, dynamic>;
    });

    test('packages the Flutter web build and disables Git builds', () {
      expect(config['framework'], isNull);
      expect(config['buildCommand'], '');
      expect(config['installCommand'], '');
      expect(config['outputDirectory'], 'build/web');
      expect(config['cleanUrls'], isFalse);
      expect(config['trailingSlash'], isFalse);
      expect(config.containsKey('routes'), isFalse);
      expect(config.containsKey('builds'), isFalse);
      final git = config['git'] as Map<String, dynamic>;
      expect(git['deploymentEnabled'], isFalse);
    });

    test('rewrites extensionless paths and leaves missing assets alone', () {
      final rewrites = config['rewrites'] as List<dynamic>;
      expect(rewrites, hasLength(1));
      final rewrite = rewrites.single as Map<String, dynamic>;
      expect(rewrite['source'], '/((?!.*\\.).*)');
      expect(rewrite['destination'], '/index.html');

      const routes = [
        '/',
        '/home',
        '/profile',
        '/profile/settings',
        '/onboarding/welcome',
        '/chapter/genesis/1',
        '/story/1',
        '/discipline',
        '/sign-in',
        '/settings',
      ];
      const files = [
        '/main.dart.js',
        '/flutter.js',
        '/flutter_bootstrap.js',
        '/flutter_service_worker.js',
        '/version.json',
        '/assets/nope.json',
        '/assets/AssetManifest.bin',
        '/canvaskit/canvaskit.wasm',
        '/icons/Icon-192.png',
      ];
      for (final path in routes) {
        expect(_rewritesToShell(path), isTrue, reason: path);
      }
      for (final path in files) {
        expect(_rewritesToShell(path), isFalse, reason: path);
      }
    });

    test('cache headers are no-cache except content-hashed files', () {
      final headers = config['headers'] as List<dynamic>;
      expect(headers, hasLength(2));

      const immutable =
          r'/:path(.*\.[a-f0-9]{8,}\.(?:js|wasm|png|jpg|jpeg|webp|gif|svg|css|bin|json|woff2|otf|ttf))';
      const revalidate =
          r'/:path((?!.*\.[a-f0-9]{8,}\.(?:js|wasm|png|jpg|jpeg|webp|gif|svg|css|bin|json|woff2|otf|ttf)$).*)';

      expect(
        _cacheControl(headers, immutable),
        'public, max-age=31536000, immutable',
      );
      expect(_cacheControl(headers, revalidate), 'no-cache');

      const revalidated = [
        '/',
        '/index.html',
        '/flutter.js',
        '/flutter_bootstrap.js',
        '/flutter_service_worker.js',
        '/main.dart.js',
        '/version.json',
        '/manifest.json',
        '/favicon.png',
        '/assets/AssetManifest.bin',
        '/canvaskit/canvaskit.js',
        '/canvaskit/canvaskit.wasm',
        '/icons/Icon-192.png',
        '/home',
        '/profile',
        '/profile/settings',
        '/onboarding/welcome',
        '/chapter/genesis/1',
        '/story/1',
        '/quiz/1',
        '/completion/1',
        '/sign-in',
        '/settings',
        '/discipline',
      ];
      const hashed = [
        '/main.a1b2c3d4.js',
        '/assets/foo.a1b2c3d4e5.js',
        '/canvaskit/canvaskit.0123abcd.wasm',
        '/icons/Icon.deadbeef.png',
      ];

      for (final path in revalidated) {
        expect(_policyFor(path), 'no-cache', reason: path);
      }
      for (final path in hashed) {
        expect(
          _policyFor(path),
          'public, max-age=31536000, immutable',
          reason: path,
        );
      }
    });
  });
}

/// Same shape path-to-regexp compiles from `vercel.json`'s rewrite source.
bool _rewritesToShell(String path) {
  return RegExp(r'^/((?!.*\.).*)$').hasMatch(path);
}

String _cacheControl(List<dynamic> headers, String source) {
  final rule = headers.cast<Map<String, dynamic>>().singleWhere(
    (rule) => rule['source'] == source,
  );
  final pairs = rule['headers'] as List<dynamic>;
  expect(pairs, hasLength(1));
  final pair = pairs.single as Map<String, dynamic>;
  expect(pair['key'], 'Cache-Control');
  return pair['value'] as String;
}

/// Mirrors the two vercel.json sources. A path must match exactly one.
String _policyFor(String path) {
  final suffix = path.startsWith('/') ? path.substring(1) : path;
  final hashed = RegExp(
    r'.*\.[a-f0-9]{8,}\.(?:js|wasm|png|jpg|jpeg|webp|gif|svg|css|bin|json|woff2|otf|ttf)$',
  );
  final immutable = hashed.hasMatch(suffix);
  final revalidate = !immutable && RegExp('.*').hasMatch(suffix);
  expect(immutable == revalidate, isFalse, reason: path);
  if (immutable) return 'public, max-age=31536000, immutable';
  return 'no-cache';
}
