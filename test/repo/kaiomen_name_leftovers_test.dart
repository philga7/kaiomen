import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// KIN-150: product-name prose left over from the Kindling → Kaiomen rename.
// Internal identifiers (package `kindling`, `KindlingColors`, hostnames,
// secret names) stay as listed in the 2026-12-12 DECISIONS entry, so this
// guard covers only the files KIN-150 renamed.
void main() {
  const oldName =
      'Kind'
      'ling';

  const files = [
    'lib/core/utils/date_utils.dart',
    'design_refs/stitch_onboarding_sabbath.html',
    'test/repo/claude_review_workflow_test.dart',
    'test/repo/smoke_command_test.dart',
    'test/repo/web_version_stamp_test.dart',
  ];

  for (final path in files) {
    test('$path no longer uses the old product name', () {
      expect(File(path).readAsStringSync(), isNot(contains(oldName)));
    });
  }
}
