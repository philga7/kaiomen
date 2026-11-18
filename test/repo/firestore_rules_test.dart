import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Firestore rules (deny-all until KIN-18)', () {
    Map<String, dynamic> readConfig() =>
        jsonDecode(File('firebase.json').readAsStringSync())
            as Map<String, dynamic>;

    test('firebase.json points firestore.rules at firestore.rules', () {
      final firestore = readConfig()['firestore'] as Map<String, dynamic>?;
      expect(firestore, isNotNull);
      expect(firestore!['rules'], 'firestore.rules');
    });

    test('firestore.rules denies every read and write', () {
      final file = File('firestore.rules');
      expect(file.existsSync(), isTrue);
      final source = file.readAsStringSync();
      expect(source, contains("rules_version = '2'"));
      expect(source, contains('allow read, write: if false;'));
    });

    test('firestore.rules has no other allow that could grant access', () {
      final source = File('firestore.rules').readAsStringSync();
      final allows = RegExp(r'allow[^;]*;').allMatches(source).toList();
      expect(allows, hasLength(1));
      expect(allows.single.group(0), 'allow read, write: if false;');
      expect(source, isNot(contains('if true')));
      expect(source, isNot(contains('request.auth')));
    });

    test('firebase.json still has no hosting key', () {
      expect(readConfig(), isNot(contains('hosting')));
    });
  });
}
