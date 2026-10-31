import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/models/xp_level.dart';
import '../../../core/utils/xp_calculator.dart';
import 'stats_provider.dart';

/// Derived XP view over [statsProvider] using [XPCalculator].
class XpState {
  const XpState({
    required this.totalXp,
    required this.level,
    required this.xpToNextLevel,
    required this.progressToNextLevel,
  });

  final int totalXp;
  final XpLevel level;
  final int xpToNextLevel;
  final double progressToNextLevel;

  /// Title-cased tier, for example `Seeker`.
  String get tierName => level.displayName;

  /// The tier after [level], or null at Servant.
  XpLevel? get nextLevel {
    final index = XpLevel.values.indexOf(level);
    if (index < 0 || index + 1 >= XpLevel.values.length) return null;
    return XpLevel.values[index + 1];
  }

  /// Distance to the next tier, for example `500 XP to Sojourner`.
  String get distanceToNextLabel =>
      AppStrings.xpDistance(xpToNextLevel, nextLevel?.displayName);

  /// [totalXp] with thousands separators, plus ` XP`.
  String get totalXpLabel {
    final raw = totalXp.toString();
    final grouped = raw.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );
    return AppStrings.xpAmount(grouped);
  }

  factory XpState.fromTotalXp(int totalXp) {
    return XpState(
      totalXp: totalXp,
      level: XPCalculator.levelForTotalXp(totalXp),
      xpToNextLevel: XPCalculator.xpToNextLevel(totalXp),
      progressToNextLevel: XPCalculator.progressToNextLevel(totalXp),
    );
  }
}

/// Thin [Notifier] that reads `totalXp` from the stats owner and awards XP
/// only through that notifier.
class XpNotifier extends Notifier<XpState> {
  @override
  XpState build() {
    final totalXp = ref.watch(statsProvider).totalXp;
    return XpState.fromTotalXp(totalXp);
  }

  /// Adds [amount] to `total_xp` via [statsProvider]. Non-positive amounts
  /// are ignored.
  Future<void> awardXp(int amount) async {
    if (amount <= 0) return;
    await ref
        .read(statsProvider.notifier)
        .update(
          (current) => current.copyWith(totalXp: current.totalXp + amount),
        );
  }
}

final xpProvider = NotifierProvider<XpNotifier, XpState>(XpNotifier.new);
