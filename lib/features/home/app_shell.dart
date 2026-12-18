import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/localization/app_strings.dart';
import '../../app/providers.dart';
import '../../core/models/accessibility_profile.dart';
import '../../core/models/app_settings.dart';
import '../../core/widgets/dastresa_logo.dart';
import '../magnifier/magnifier_screen.dart';
import '../settings/settings_screen.dart';
import 'home_screen.dart';

const double _tabletBreakpoint = 600;
const double _extendedRailBreakpoint = 840;

/// Adaptive Material 3 shell with NavigationDrawer (hamburger menu),
/// NavigationBar on compact screens, and NavigationRail on tablets.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _index = 0;

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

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
      2 => SettingsScreen(onOpenMenu: _openDrawer),
      _ => HomeScreen(
          onOpenMagnifier: () => _selectTab(1),
          onOpenSettings: () => _selectTab(2),
          onOpenMenu: _openDrawer,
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

  Widget _buildDrawer(AppStrings strings, AppSettings settings) {
    final theme = Theme.of(context);
    final fa = settings.language == AppLanguage.fa;
    final controller = ref.read(settingsControllerProvider.notifier);

    return NavigationDrawer(
      selectedIndex: _index,
      onDestinationSelected: (index) {
        Navigator.of(context).pop();
        _selectTab(index);
      },
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
          child: Row(
            children: [
              const DastresaLogo(size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(strings.appName, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 2),
                    Text(strings.tagline, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(indent: 20, endIndent: 20),
        const SizedBox(height: 8),
        NavigationDrawerDestination(
          icon: const Icon(Icons.home_outlined),
          selectedIcon: const Icon(Icons.home_rounded),
          label: Text(strings['home_tab']),
        ),
        NavigationDrawerDestination(
          icon: const Icon(Icons.zoom_in_outlined),
          selectedIcon: const Icon(Icons.zoom_in_rounded),
          label: Text(strings['magnifier_tab']),
        ),
        NavigationDrawerDestination(
          icon: const Icon(Icons.settings_outlined),
          selectedIcon: const Icon(Icons.settings_rounded),
          label: Text(strings['settings']),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Divider(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          child: Text(
            strings['home_profiles'],
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final profile in AccessibilityProfile.all)
                ChoiceChip(
                  label: Text(profile.label(fa)),
                  selected: settings.profileId == profile.id,
                  onSelected: (_) => controller.applyProfile(profile.id),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings['privacy_short'],
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final settings = ref.watch(settingsControllerProvider);
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= _tabletBreakpoint;
        final extendedRail = constraints.maxWidth >= _extendedRailBreakpoint;
        final body = _buildBody(useRail);

        if (useRail) {
          return Scaffold(
            key: _scaffoldKey,
            drawer: _buildDrawer(strings, settings),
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
                    child: Column(
                      children: [
                        IconButton(
                          tooltip: strings['reader_menu'],
                          onPressed: _openDrawer,
                          icon: const Icon(Icons.menu_rounded, size: 28),
                        ),
                        const SizedBox(height: 8),
                        const DastresaLogo(size: 44),
                      ],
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
          key: _scaffoldKey,
          drawer: _buildDrawer(strings, settings),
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
