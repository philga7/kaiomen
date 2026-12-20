import 'package:flutter/material.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/constants/breakpoints.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_spacing.dart';
import 'package:kindling/core/theme/kindling_colors.dart';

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

  static const double _railWidth = 80;
  static const double _wideBarHeight = 56;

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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: KindlingColors.of(context).rule,
                    ),
                    // The spacer already clears the left inset; stop the
                    // bar's own SafeArea from padding it a second time.
                    MediaQuery.removePadding(
                      context: context,
                      removeLeft: true,
                      child: _bottomBar(context, height: _wideBarHeight),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _bottomBar(BuildContext context, {double? height}) {
    final labelStyle = Theme.of(context).textTheme.labelSmall;
    return NavigationBarTheme(
      data: NavigationBarThemeData(
        backgroundColor: KindlingColors.of(context).parchment,
        surfaceTintColor: Colors.transparent,
        indicatorColor: KindlingColors.of(context).card,
        iconTheme: _stateProperty<IconThemeData>(
          IconThemeData(color: AppColors.amber),
          IconThemeData(color: KindlingColors.of(context).textSecondary),
        ),
        labelTextStyle: _stateProperty<TextStyle?>(
          labelStyle?.copyWith(color: KindlingColors.of(context).amberInk),
          labelStyle?.copyWith(color: KindlingColors.of(context).textSecondary),
        ),
      ),
      child: NavigationBar(
        height: height,
        selectedIndex: currentIndex,
        onDestinationSelected: onDestinationSelected,
        destinations: [
          for (final d in _destinations)
            NavigationDestination(icon: Icon(d.icon), label: d.label),
        ],
      ),
    );
  }

  Widget _rail(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.labelSmall;
    return Material(
      key: railKey,
      color: KindlingColors.of(context).parchment,
      child: SizedBox(
        width: _railWidth,
        child: Column(
          children: [
            for (var i = 0; i < _destinations.length; i++)
              Expanded(
                child: InkWell(
                  onTap: () => onDestinationSelected(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _destinations[i].icon,
                        color: i == currentIndex
                            ? AppColors.amber
                            : KindlingColors.of(context).textSecondary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _destinations[i].label,
                        textAlign: TextAlign.center,
                        style: labelStyle?.copyWith(
                          color: i == currentIndex
                              ? KindlingColors.of(context).amberInk
                              : KindlingColors.of(context).textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static WidgetStateProperty<T> _stateProperty<T>(T selected, T unselected) {
    return WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected) ? selected : unselected,
    );
  }
}
