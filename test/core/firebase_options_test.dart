import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/firebase_options.dart';

void main() {
  group('DefaultFirebaseOptions.web', () {
    test('points at the kindling-prod web app', () {
      const web = DefaultFirebaseOptions.web;
      expect(web.appId, '1:8133713019:web:f0c6302cec2e375b3616de');
      expect(web.projectId, 'kindling-prod-7eded');
      expect(web.authDomain, 'kindling-prod-7eded.firebaseapp.com');
    });

    test('shares project and sender id with android and ios', () {
      const web = DefaultFirebaseOptions.web;
      for (final native in [
        DefaultFirebaseOptions.android,
        DefaultFirebaseOptions.ios,
      ]) {
        expect(web.projectId, native.projectId, reason: native.appId);
        expect(
          web.messagingSenderId,
          native.messagingSenderId,
          reason: native.appId,
        );
      }
    });
  });
}
