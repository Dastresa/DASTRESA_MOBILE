import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/localization/app_strings.dart';
import '../../app/providers.dart';
import '../../core/models/accessibility_profile.dart';
import '../../core/models/app_settings.dart';
import '../../core/widgets/adaptive_content.dart';
import '../../core/widgets/dastresa_logo.dart';
import '../magnifier/magnifier_screen.dart';
import '../settings/settings_screen.dart';
import 'home_screen.dart';

/// Adaptive Material 3 shell:
/// - Compact (`< 600`): bottom NavigationBar + modal NavigationDrawer.
/// - Medium (`600 – 839`): persistent NavigationRail on the start edge.
/// - Expanded (`>= 840`): persistent NavigationDrawer on the start edge.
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

  Widget _buildBody({
    required bool constrainWidth,
    required bool showMenuButton,
  }) {
    final Widget page = switch (_index) {
      1 => const MagnifierScreen(),
      2 => SettingsScreen(onOpenMenu: showMenuButton ? _openDrawer : null),
      _ => HomeScreen(
          onOpenMagnifier: () => _selectTab(1),
          onOpenSettings: () => _selectTab(2),
          onOpenMenu: showMenuButton ? _openDrawer : null,
        ),
    };

    if (!constrainWidth || _index == 1) return page;
    return AdaptiveContent(child: page);
  }

  Widget _buildRail(AppStrings strings) {
    return NavigationRail(
      selectedIndex: _index,
      onDestinationSelected: _selectTab,
      labelType: NavigationRailLabelType.all,
      leading: const Padding(
        padding: EdgeInsets.only(top: 8, bottom: 6),
        child: DastresaLogo(size: 40),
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
    );
  }

  Widget _buildDrawer(
    AppStrings strings,
    AppSettings settings, {
    required bool persistent,
  }) {
    final theme = Theme.of(context);
    final fa = settings.language == AppLanguage.fa;
    final controller = ref.read(settingsControllerProvider.notifier);

    return NavigationDrawer(
      selectedIndex: _index,
      onDestinationSelected: (index) {
        if (!persistent) Navigator.of(context).pop();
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
        final width = constraints.maxWidth;
        final isCompact = width < kCompactBreakpoint;
        final isExpanded = width >= kExpandedBreakpoint;

        final page = _buildBody(
          constrainWidth: !isCompact,
          showMenuButton: isCompact,
        );

        final Widget body;
        if (isExpanded) {
          body = Row(
            children: [
              SafeArea(
                child: _buildDrawer(strings, settings, persistent: true),
              ),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: theme.dividerColor,
              ),
              Expanded(child: page),
            ],
          );
        } else if (!isCompact) {
          body = Row(
            children: [
              SafeArea(child: _buildRail(strings)),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: theme.dividerColor,
              ),
              Expanded(child: page),
            ],
          );
        } else {
          body = page;
        }

        return Scaffold(
          key: _scaffoldKey,
          drawer: isCompact
              ? _buildDrawer(strings, settings, persistent: false)
              : null,
          body: body,
          bottomNavigationBar: isCompact
              ? DecoratedBox(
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
                )
              : null,
        );
      },
    );
  }
}
