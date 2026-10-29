import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Light-only surface and body tokens. `parchmentDark` and `textSecondaryDark`
/// are the dark pair and are not banned.
final _banned = RegExp(
  r'AppColors\.(parchment|cardLight|textPrimary|textSecondary)(?![A-Za-z0-9_])',
);

/// Samples the 2026-10-27 theme decision keeps on purpose, plus hits already
/// in the tree that this guard does not repaint.
const _allowlist = <String, Set<String>>{
  'lib/features/auth/screens/sign_in_screen.dart': {
    'foregroundColor: AppColors.textPrimary,',
    'color: AppColors.textPrimary,',
  },
  'lib/features/discipline/screens/chapter_reader_screen.dart': {
    'color: AppColors.textPrimary.withValues(alpha: 0.3),',
  },
  'lib/features/gamification/screens/home_screen.dart': {
    'color: AppColors.textPrimary,',
    'color: AppColors.parchment,',
    'AppColors.textPrimary.withValues(alpha: 0.6),',
  },
  'lib/features/gamification/screens/profile_screen.dart': {
    'foreground = AppColors.textPrimary;',
  },
  'lib/features/settings/screens/settings_screen.dart': {
    ': AppColors.parchment;',
    ': AppColors.textSecondary;',
  },
};

void main() {
  test('features do not add light-only surface or body tokens', () {
    final violations = <String>[];
    for (final file in Directory('lib/features').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (!_banned.hasMatch(line)) continue;
        final trimmed = line.trim();
        final allowed = _allowlist[file.path] ?? const <String>{};
        if (allowed.contains(trimmed)) continue;
        violations.add('${file.path}:${i + 1}: $trimmed');
      }
    }
    expect(violations, isEmpty);
  });

  test('app_button and app_card are empty of light-only tokens', () {
    for (final path in [
      'lib/shared/widgets/app_button.dart',
      'lib/shared/widgets/app_card.dart',
    ]) {
      final text = File(path).readAsStringSync();
      expect(text.trim(), isEmpty, reason: path);
      expect(_banned.hasMatch(text), isFalse, reason: path);
    }
  });
}
