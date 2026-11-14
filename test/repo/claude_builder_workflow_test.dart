import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final jobs = _workflowJobs();

  test('exactly one job matches an @claude mention per event type', () {
    const events = [
      'issues',
      'issue_comment',
      'pull_request_review_comment',
      'pull_request_review',
    ];

    for (final event in events) {
      final matches = jobs.where((job) => job.matchesMention(event)).toList();
      expect(matches.map((job) => '${job.file}:${job.id}'), [
        'claude.yml:build',
      ], reason: event);
    }
  });

  test('claude-review.yml review job runs only on pull_request', () {
    final reviewJobs = jobs.where((job) => job.file == 'claude-review.yml');
    final review = reviewJobs.single;

    expect(review.id, 'review');
    expect(review.onEvents, {'pull_request'});
    expect(review.ifText, contains("github.event_name == 'pull_request'"));
    expect(review.ifText, isNot(contains('@claude')));
    expect(
      File('.github/workflows/claude-review.yml').readAsStringSync(),
      isNot(contains('name: claude-mention')),
    );
  });

  test('the build job is owner or member only, one run per issue or PR', () {
    final build = jobs.singleWhere((job) => job.file == 'claude.yml');
    final text = File('.github/workflows/claude.yml').readAsStringSync();

    expect(build.ifText, contains('["OWNER","MEMBER","COLLABORATOR"]'));
    expect(build.ifText, contains("'opened'"));
    expect(build.ifText, isNot(contains("'assigned'")));
    expect(build.ifText, isNot(contains('draft')));
    expect(text, contains('timeout-minutes: 30'));
    expect(text, contains('--model claude-sonnet-5-5'));
    expect(
      text,
      contains(
        r'group: claude-build-${{ github.event.issue.number || github.event.pull_request.number }}',
      ),
    );
    expect(text, contains('cancel-in-progress: false'));
  });
}

class _WorkflowJob {
  _WorkflowJob({
    required this.file,
    required this.id,
    required this.onEvents,
    required this.ifText,
  });

  final String file;
  final String id;
  final Set<String> onEvents;
  final String ifText;

  bool matchesMention(String event) {
    return onEvents.contains(event) &&
        ifText.contains('@claude') &&
        ifText.contains("github.event_name == '$event'");
  }
}

List<_WorkflowJob> _workflowJobs() {
  final dir = Directory('.github/workflows');
  final jobs = <_WorkflowJob>[];
  for (final entity in dir.listSync()) {
    if (entity is! File || !entity.path.endsWith('.yml')) continue;
    jobs.addAll(_parseWorkflow(entity));
  }
  jobs.sort((a, b) {
    final byFile = a.file.compareTo(b.file);
    if (byFile != 0) return byFile;
    return a.id.compareTo(b.id);
  });
  return jobs;
}

List<_WorkflowJob> _parseWorkflow(File file) {
  final lines = file.readAsLinesSync();
  final onEvents = _blockKeys(lines, 'on:');
  final jobSpans = _childSpans(lines, 'jobs:');
  return [
    for (final span in jobSpans)
      _WorkflowJob(
        file: file.uri.pathSegments.last,
        id: span.key,
        onEvents: onEvents,
        ifText: _ifText(lines.sublist(span.start, span.end)),
      ),
  ];
}

Set<String> _blockKeys(List<String> lines, String header) {
  final span = _rootSpan(lines, header);
  if (span == null) return {};
  final keys = <String>{};
  for (final line in lines.sublist(span.start, span.end)) {
    final match = RegExp(r'^  ([A-Za-z0-9_-]+):').firstMatch(line);
    if (match != null) keys.add(match.group(1)!);
  }
  return keys;
}

List<({String key, int start, int end})> _childSpans(
  List<String> lines,
  String header,
) {
  final span = _rootSpan(lines, header);
  if (span == null) return [];
  final children = <({String key, int start, int end})>[];
  final keyPattern = RegExp(r'^  ([A-Za-z0-9_-]+):');
  int? start;
  String? key;
  for (var i = span.start; i < span.end; i++) {
    final match = keyPattern.firstMatch(lines[i]);
    if (match == null) continue;
    if (key != null && start != null) {
      children.add((key: key, start: start, end: i));
    }
    key = match.group(1);
    start = i + 1;
  }
  if (key != null && start != null) {
    children.add((key: key, start: start, end: span.end));
  }
  return children;
}

({int start, int end})? _rootSpan(List<String> lines, String header) {
  final start = lines.indexWhere((line) => line == header);
  if (start == -1) return null;
  var end = lines.length;
  for (var i = start + 1; i < lines.length; i++) {
    final line = lines[i];
    if (line.isEmpty || line.startsWith(' ') || line.startsWith('#')) {
      continue;
    }
    end = i;
    break;
  }
  return (start: start + 1, end: end);
}

String _ifText(List<String> jobLines) {
  final ifIndex = jobLines.indexWhere(
    (line) => line.trimLeft().startsWith('if:'),
  );
  if (ifIndex == -1) return '';
  final header = jobLines[ifIndex];
  final inline = header.trim().replaceFirst(RegExp(r'^if:\s*\|?\s*'), '');
  if (!header.trim().endsWith('|') && inline.isNotEmpty) return inline;

  final block = <String>[inline];
  final indent = RegExp(r'^(\s*)').firstMatch(header)!.group(1)!.length;
  for (final line in jobLines.skip(ifIndex + 1)) {
    if (line.trim().isEmpty) {
      block.add(line);
      continue;
    }
    final lineIndent = RegExp(r'^(\s*)').firstMatch(line)!.group(1)!.length;
    if (lineIndent <= indent) break;
    block.add(line);
  }
  return block.join('\n');
}