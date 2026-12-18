import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/localization/app_strings.dart';
import '../magnifier/magnifier_screen.dart';
import '../settings/settings_screen.dart';
import 'home_screen.dart';

/// Top-level Material 3 NavigationBar shell for the simplified mobile hub.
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

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);

    final Widget body = switch (_index) {
      1 => const MagnifierScreen(),
      2 => const SettingsScreen(),
      _ => HomeScreen(
          onOpenMagnifier: () => _selectTab(1),
          onOpenSettings: () => _selectTab(2),
        ),
    };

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
  }
}
