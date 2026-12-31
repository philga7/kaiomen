import 'package:flutter/material.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/constants/breakpoints.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_spacing.dart';
import 'package:kindling/core/theme/kindling_colors.dart';
import 'package:kindling/core/theme/ledger_text.dart';
import 'package:kindling/core/widgets/focus_ring.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.child,
    super.key,
  });

  /// Wide-screen nav. Not a [NavigationRail]: that widget's semantics never
  /// reach the web accessibility tree, including an explicit overlay.
  static const railKey = Key('app-rail');

  /// 1px `rule` above the bottom tab bar (KIN-169).
  static const barRuleKey = Key('app-bar-rule');

  /// 2px amber bar on the active tab, in the bar and in the rail (KIN-169).
  static const activeBarKey = Key('app-active-bar');

  static const double _railWidth = 80;
  static const double _wideBarHeight = 56;
  static const double _compactBarHeight = 64;
  static const double _activeBarThickness = 2;

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget child;

  static const _destinations = <({String label, IconData icon})>[
    (label: AppStrings.navBigStory, icon: Icons.menu_book),
    (label: AppStrings.navDiscipline, icon: Icons.local_fire_department),
    (label: AppStrings.navProfile, icon: Icons.person),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final sizeClass = Breakpoints.classify(constraints.maxWidth);
        if (sizeClass == WindowSizeClass.compact) {
          return Scaffold(
            backgroundColor: KindlingColors.of(context).parchment,
            body: child,
            bottomNavigationBar: _bottomBar(context),
          );
        }
        return Scaffold(
          backgroundColor: KindlingColors.of(context).parchment,
          body: Row(
            children: [
              SafeArea(right: false, child: _rail(context)),
              VerticalDivider(width: 1, color: KindlingColors.of(context).card),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: Breakpoints.maxContentWidth,
                    ),
                    child: child,
                  ),
                ),
              ),
            ],
          ),
          // Flutter web emits tab semantics for NavigationBar and not for the
          // leading column, so the bar stays as the accessible nav at this
          // width (KIN-92). KIN-164 keeps it slim and under the content
          // column, as a page footer, so it does not crowd the page.
          bottomNavigationBar: _wideBottomBar(context),
        );
      },
    );
  }

  Widget _wideBottomBar(BuildContext context) {
    return Row(
      children: [
        // The rail sits in a SafeArea, so a left inset widens it (KIN-177).
        SizedBox(width: _railWidth + 1 + MediaQuery.paddingOf(context).left),
        Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: Breakpoints.maxContentWidth,
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                // The spacer already clears the left inset; stop the
                // bar's own SafeArea from padding it a second time.
                child: MediaQuery.removePadding(
                  context: context,
                  removeLeft: true,
                  child: _bottomBar(context, height: _wideBarHeight),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Ledger tab bar (KIN-169): a 1px top rule, mono uppercase labels and a
  /// 2px amber bar on the active tab.
  ///
  /// It stays a [NavigationBar] so Flutter web keeps the tab bar and tab
  /// roles (KIN-92). Each destination keeps its sentence-case `label`, hidden
  /// with [NavigationDestinationLabelBehavior.alwaysHide] but still read out
  /// and used for the tooltip; the uppercase label is drawn under the icon
  /// and kept out of semantics.
  Widget _bottomBar(BuildContext context, {double? height}) {
    final colors = KindlingColors.of(context);
    final barHeight = height ?? _compactBarHeight;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 1,
          width: double.infinity,
          child: ColoredBox(key: barRuleKey, color: colors.rule),
        ),
        Stack(
          children: [
            NavigationBarTheme(
              data: NavigationBarThemeData(
                backgroundColor: colors.parchment,
                surfaceTintColor: Colors.transparent,
                indicatorColor: Colors.transparent,
                overlayColor: Theme.of(context).brightness == Brightness.dark
                    ? WidgetStateProperty.resolveWith(_barOverlay)
                    : null,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
              ),
              child: NavigationBar(
                height: barHeight,
                selectedIndex: currentIndex,
                onDestinationSelected: onDestinationSelected,
                destinations: [
                  for (final d in _destinations)
                    FocusRing(
                      child: NavigationDestination(
                        icon: _NavGlyph(icon: d.icon, label: d.label),
                        selectedIcon: _NavGlyph(
                          icon: d.icon,
                          label: d.label,
                          selected: true,
                        ),
                        label: d.label,
                      ),
                    ),
                ],
              ),
            ),
            Positioned.fill(
              bottom: null,
              // Same horizontal insets as the NavigationBar's own SafeArea,
              // so each slot lines up with its tab.
              child: IgnorePointer(
                child: SafeArea(
                  top: false,
                  bottom: false,
                  child: Row(
                    children: [
                      for (var i = 0; i < _destinations.length; i++)
                        Expanded(
                          child: i == currentIndex
                              ? const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: AppSpacing.xl,
                                  ),
                                  child: SizedBox(
                                    height: _activeBarThickness,
                                    child: ColoredBox(
                                      key: activeBarKey,
                                      color: AppColors.amber,
                                    ),
                                  ),
                                )
                              : const SizedBox(height: _activeBarThickness),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// No focus fill: Material's pill would cut through the label, and the
  /// [FocusRing] marks focus. Null keeps the default.
  static Color? _barOverlay(Set<WidgetState> states) =>
      states.contains(WidgetState.focused) &&
          !states.contains(WidgetState.pressed)
      ? Colors.transparent
      : null;

  Widget _rail(BuildContext context) {
    return Material(
      key: railKey,
      color: KindlingColors.of(context).parchment,
      child: SizedBox(
        width: _railWidth,
        child: Column(
          children: [
            for (var i = 0; i < _destinations.length; i++)
              Expanded(
                child: Semantics(
                  label: _destinations[i].label,
                  button: true,
                  selected: i == currentIndex,
                  child: FocusRing(
                    child: InkResponse(
                      containedInkWell: true,
                      highlightShape: BoxShape.rectangle,
                      onTap: () => onDestinationSelected(i),
                      child: Stack(
                        children: [
                          Center(
                            child: _NavGlyph(
                              icon: _destinations[i].icon,
                              label: _destinations[i].label,
                              selected: i == currentIndex,
                            ),
                          ),
                          if (i == currentIndex)
                            const Positioned(
                              left: 0,
                              top: AppSpacing.xl,
                              bottom: AppSpacing.xl,
                              width: _activeBarThickness,
                              child: ColoredBox(
                                key: activeBarKey,
                                color: AppColors.amber,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Icon over a mono uppercase label. The label is drawn only; screen readers
/// get the sentence-case label from the destination (KIN-169).
class _NavGlyph extends StatelessWidget {
  const _NavGlyph({
    required this.icon,
    required this.label,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: selected ? AppColors.amber : colors.textSecondary),
        const SizedBox(height: AppSpacing.xs),
        ExcludeSemantics(
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Text(
              label.toUpperCase(),
              textAlign: TextAlign.center,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              style: LedgerText.of(context).kicker.copyWith(
                color: selected ? colors.amberInk : colors.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
