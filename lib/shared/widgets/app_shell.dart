import 'package:flutter/material.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/constants/breakpoints.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/kindling_colors.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.child,
    super.key,
  });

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
        );
      },
    );
  }

  Widget _bottomBar(BuildContext context) {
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
          labelStyle?.copyWith(color: AppColors.amber),
          labelStyle?.copyWith(color: KindlingColors.of(context).textSecondary),
        ),
      ),
      child: NavigationBar(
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
    return NavigationRail(
      selectedIndex: currentIndex,
      onDestinationSelected: onDestinationSelected,
      labelType: NavigationRailLabelType.all,
      backgroundColor: KindlingColors.of(context).parchment,
      indicatorColor: KindlingColors.of(context).card,
      selectedIconTheme: IconThemeData(color: AppColors.amber),
      unselectedIconTheme: IconThemeData(
        color: KindlingColors.of(context).textSecondary,
      ),
      selectedLabelTextStyle: labelStyle?.copyWith(color: AppColors.amber),
      unselectedLabelTextStyle: labelStyle?.copyWith(
        color: KindlingColors.of(context).textSecondary,
      ),
      destinations: [
        for (final d in _destinations)
          NavigationRailDestination(icon: Icon(d.icon), label: Text(d.label)),
      ],
    );
  }

  static WidgetStateProperty<T> _stateProperty<T>(T selected, T unselected) {
    return WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected) ? selected : unselected,
    );
  }
}
