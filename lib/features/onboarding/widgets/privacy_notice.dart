import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/widgets/focus_ring.dart';

/// The privacy line on Welcome. Only "Privacy" is a link.
///
/// The link's touch area is 44px tall and grows downward from the last line,
/// so the lines stay evenly spaced. That area is also the gap to whatever
/// comes below.
class PrivacyNotice extends StatelessWidget {
  const PrivacyNotice({required this.onPrivacyTap, super.key});

  static const linkKey = Key('privacy-notice-link');

  static const double _fontSize = 14;
  static const double _lineHeight = 20;
  static const double _minTarget = 44;

  final VoidCallback onPrivacyTap;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontSize: _fontSize,
      height: _lineHeight / _fontSize,
      color: colors.textSecondary,
    );
    // The paragraph scales the link along with its text, so size it unscaled.
    final scale = MediaQuery.textScalerOf(context).scale(_fontSize) / _fontSize;
    final targetHeight = math.max(_lineHeight, _minTarget / scale);

    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: AppStrings.privacyNotice),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Semantics(
              container: true,
              link: true,
              child: FocusRing(
                borderRadius: BorderRadius.circular(AppRadius.chip),
                outside: true,
                // The button below touches the link and would cover the
                // bottom line.
                inset: const EdgeInsets.only(bottom: 2 * FocusRing.width),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    key: linkKey,
                    onTap: onPrivacyTap,
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: _minTarget / scale,
                        minHeight: targetHeight,
                      ),
                      child: Text(
                        AppStrings.privacyLink,
                        textScaler: TextScaler.noScaling,
                        style: style?.copyWith(
                          color: colors.amberInk,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                          decorationColor: colors.amberInk,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      textAlign: TextAlign.center,
      style: style,
    );
  }
}
