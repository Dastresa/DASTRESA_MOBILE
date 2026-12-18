import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/localization/app_strings.dart';
import '../magnifier/magnifier_screen.dart';
import '../settings/settings_screen.dart';
import 'home_screen.dart';

const double _tabletBreakpoint = 600;
const double _extendedRailBreakpoint = 840;

/// Adaptive Material 3 shell: NavigationBar on compact screens, NavigationRail
/// on medium/expanded screens (tablets/foldables).
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _index = 0;

  Future<void> _selectTab(int next) async {
    if (next == _index) return;
    if (next == 2) {
      final unlocked = await unlockSettingsGate(context, ref);
      if (!unlocked || !mounted) return;
    }
    setState(() => _index = next);
  }

  Widget _buildBody(bool constrainWidth) {
    final Widget page = switch (_index) {
      1 => const MagnifierScreen(),
      2 => const SettingsScreen(),
      _ => HomeScreen(
          onOpenMagnifier: () => _selectTab(1),
          onOpenSettings: () => _selectTab(2),
        ),
    };

    if (!constrainWidth || _index == 1) return page;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: page,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= _tabletBreakpoint;
        final extendedRail = constraints.maxWidth >= _extendedRailBreakpoint;
        final body = _buildBody(useRail);

        if (useRail) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: _selectTab,
                  extended: extendedRail,
                  minWidth: 80,
                  minExtendedWidth: 210,
                  labelType: extendedRail
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary
                            .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.colorScheme.primary,
                          width: 1.8,
                        ),
                      ),
                      child: Icon(
                        Icons.accessibility_new_rounded,
                        color: theme.colorScheme.primary,
                        size: 24,
                      ),
                    ),
                  ),
                  destinations: [
                    NavigationRailDestination(
                      icon: const Icon(Icons.home_outlined),
                      selectedIcon: const Icon(Icons.home_rounded),
                      label: Text(strings['home_tab']),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(Icons.zoom_in_outlined),
                      selectedIcon: const Icon(Icons.zoom_in_rounded),
                      label: Text(strings['magnifier_tab']),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(Icons.settings_outlined),
                      selectedIcon: const Icon(Icons.settings_rounded),
                      label: Text(strings['settings']),
                    ),
                  ],
                ),
                VerticalDivider(width: 1, color: theme.dividerColor),
                Expanded(child: body),
              ],
            ),
          );
        }

        return Scaffold(
          body: body,
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: theme.dividerColor, width: 1),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _selectTab,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home_rounded),
                  label: strings['home_tab'],
                ),
                NavigationDestination(
                  icon: const Icon(Icons.zoom_in_outlined),
                  selectedIcon: const Icon(Icons.zoom_in_rounded),
                  label: strings['magnifier_tab'],
                ),
                NavigationDestination(
                  icon: const Icon(Icons.settings_outlined),
                  selectedIcon: const Icon(Icons.settings_rounded),
                  label: strings['settings'],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
