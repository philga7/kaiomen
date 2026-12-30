import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Firestore rules (a reader reaches only their own data)', () {
    Map<String, dynamic> readConfig() =>
        jsonDecode(File('firebase.json').readAsStringSync())
            as Map<String, dynamic>;

    /// The rules on one line, without comments, so layout doesn't matter.
    String readRules() => File('firestore.rules')
        .readAsStringSync()
        .replaceAll(RegExp(r'//.*'), '')
        .replaceAll(RegExp(r'\s+'), ' ');

    test('firebase.json points firestore.rules at firestore.rules', () {
      final firestore = readConfig()['firestore'] as Map<String, dynamic>?;
      expect(firestore, isNotNull);
      expect(firestore!['rules'], 'firestore.rules');
    });

    test('every allow needs isOwner and the expected shape', () {
      final rules = readRules();
      expect(rules, contains("rules_version = '2';"));
      final allows = RegExp(
        r'\ballow\b[^;]*;',
      ).allMatches(rules).map((m) => m.group(0)!).toList();
      // The exact list, so a dropped check or a new field fails here too.
      expect(allows, [
        // No delete: a client replaces the record with a marker instead.
        'allow get: if isOwner(uid);',
        'allow create, update: if isOwner(uid) '
            '&& (resource == null || !isMarker(resource.data)) '
            "&& request.resource.data.keys().hasOnly(['deleted_at']) "
            '&& request.resource.data.deleted_at == request.time;',
        'allow create, update: if isOwner(uid) '
            '&& (resource == null || !isMarker(resource.data)) '
            '&& request.resource.data.keys().hasOnly([ '
            "'schema', 'updated_at', 'stats', 'settings', "
            "'big_story_progress', 'discipline_progress', 'quiz_results']) "
            '&& request.resource.data.schema == 1 '
            '&& request.resource.data.updated_at == request.time '
            '&& request.resource.data.stats is map '
            '&& request.resource.data.settings is map '
            '&& request.resource.data.big_story_progress is map '
            '&& request.resource.data.discipline_progress is map '
            '&& request.resource.data.quiz_results is map;',
        'allow read, delete: if isOwner(uid);',
        'allow create, update: if isOwner(uid) '
            r'&& !isMarker(get(/databases/$(database)/documents/users/$(uid))'
            '.data) '
            r"&& month.matches('^[0-9]{4}-[0-9]{2}$') "
            "&& request.resource.data.keys().hasOnly(['entries', 'updated_at']) "
            '&& request.resource.data.entries is map '
            '&& request.resource.data.updated_at == request.time;',
      ]);
    });

    test('isOwner needs the matching uid and a linked Google account', () {
      final functions = RegExp(
        r'function [^}]*\}',
      ).allMatches(readRules()).map((m) => m.group(0)).toList();
      expect(functions, [
        'function isOwner(uid) { '
            'return request.auth != null '
            '&& request.auth.uid == uid '
            "&& 'google.com' in request.auth.token.firebase.identities; }",
        "function isMarker(data) { return 'deleted_at' in data; }",
      ]);
    });

    test('only the reader record and its ledger months are matched', () {
      final paths = RegExp(
        r'\bmatch (/\S+)',
      ).allMatches(readRules()).map((m) => m.group(1)).toList();
      expect(paths, [
        '/databases/{database}/documents',
        '/users/{uid}',
        '/ledger/{month}',
      ]);
    });

    test('firebase.json still has no hosting key', () {
      expect(readConfig(), isNot(contains('hosting')));
    });
  });
}
