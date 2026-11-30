import 'package:flutter/material.dart';

import '../theme/theme.dart';

@immutable
class NavTabItem {
  const NavTabItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Material 3 [NavigationBar] enhanced with a smooth sliding selection pill.
class SlidingNavigationBar extends StatelessWidget {
  const SlidingNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.items,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<NavTabItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final duration = AppMotion.resolve(context, AppMotion.normal);
    final count = items.length;
    final alignX = count <= 1 ? 0.0 : -1.0 + (2.0 * selectedIndex / (count - 1));

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(
            color: colors.border,
            width: AppSpacing.borderWidth,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final slotWidth = constraints.maxWidth / count;
            final pillWidth = (slotWidth - AppSpacing.s4).clamp(48.0, 68.0);
            return Stack(
              alignment: Alignment.topCenter,
              children: <Widget>[
                // Sliding rounded-full indicator pill behind the selected icon.
                Positioned.fill(
                  child: IgnorePointer(
                    child: Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.s3),
                      child: AnimatedAlign(
                        duration: duration,
                        curve: AppMotion.curve,
                        alignment: Alignment(alignX, -1.0),
                        child: SizedBox(
                          width: slotWidth,
                          height: AppSpacing.s8,
                          child: Center(
                            child: AnimatedContainer(
                              duration: duration,
                              curve: AppMotion.curve,
                              width: pillWidth,
                              height: AppSpacing.s8,
                              decoration: BoxDecoration(
                                color: colors.accentSoft,
                                borderRadius: AppRadius.pillBorder,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                NavigationBar(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onDestinationSelected,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  destinations: items
                      .map(
                        (item) => NavigationDestination(
                          icon: Icon(item.icon),
                          selectedIcon: Icon(item.selectedIcon),
                          label: item.label,
                        ),
                      )
                      .toList(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
