import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/l10n/app_strings.dart';
import 'core/theme/viora_theme.dart';
import 'screens/ai_studio_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/home_feed_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/reels_screen.dart';
import 'state/viora_store.dart';
import 'widgets/viora_artwork.dart';

void main() {
  runApp(const VioraApp());
}

class VioraApp extends StatefulWidget {
  const VioraApp({super.key, this.store});

  final VioraStore? store;

  @override
  State<VioraApp> createState() => _VioraAppState();
}

class _VioraAppState extends State<VioraApp> {
  late final VioraStore _store = widget.store ?? VioraStore();

  @override
  void dispose() {
    if (widget.store == null) {
      _store.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return VioraScope(
      store: _store,
      child: AnimatedBuilder(
        animation: _store,
        builder: (context, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: _store.appName,
            themeMode: _store.themeMode,
            theme: VioraTheme.buildLightTheme(),
            darkTheme: VioraTheme.buildDarkTheme(),
            locale: _store.locale,
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const VioraMainShell(),
          );
        },
      ),
    );
  }
}

/// Adaptive Shell with floating frosted-purple Bottom Nav on phones
/// and NavigationRail on wide Windows / Web viewports.
class VioraMainShell extends StatelessWidget {
  const VioraMainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final store = VioraScope.of(context);
    final s = AppStrings(store.isArabic);
    final palette = context.viora;
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 840;

    final screens = [
      TickerMode(
        enabled: store.currentTab == 0,
        child: const HomeFeedScreen(),
      ),
      TickerMode(
        enabled: store.currentTab == 1,
        child: const ExploreScreen(),
      ),
      TickerMode(
        enabled: store.currentTab == 2,
        child: const AiStudioScreen(),
      ),
      TickerMode(
        enabled: store.currentTab == 3,
        child: const ReelsScreen(),
      ),
      TickerMode(
        enabled: store.currentTab == 4,
        child: const ProfileScreen(),
      ),
    ];

    final currentScreen = IndexedStack(
      index: store.currentTab,
      children: screens,
    );

    if (isWide) {
      return Scaffold(
        backgroundColor: palette.bg,
        body: Row(
          children: [
            NavigationRail(
              backgroundColor: palette.surface,
              selectedIndex: store.currentTab,
              onDestinationSelected: store.setTab,
              labelType: NavigationRailLabelType.all,
              indicatorColor: VioraColors.royalPurple.withValues(alpha: 0.28),
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: VioraGradients.storyRing,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.auto_awesome,
                          color: Colors.white, size: 22),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      store.appName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              destinations: [
                NavigationRailDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home_rounded,
                      color: VioraColors.softOrchid),
                  label: Text(s.navHome),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.explore_outlined),
                  selectedIcon: const Icon(Icons.explore_rounded,
                      color: VioraColors.softOrchid),
                  label: Text(s.navExplore),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.auto_fix_high_outlined),
                  selectedIcon: const Icon(Icons.auto_awesome,
                      color: VioraColors.neonMagenta),
                  label: Text(s.navStudio),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.smart_display_outlined),
                  selectedIcon: const Icon(Icons.smart_display_rounded,
                      color: VioraColors.softOrchid),
                  label: Text(s.navReels),
                ),
                NavigationRailDestination(
                  icon: VioraAvatar(
                      user: store.currentUser, radius: 13, showRing: false),
                  selectedIcon:
                      VioraAvatar(user: store.currentUser, radius: 13),
                  label: Text(s.navProfile),
                ),
              ],
            ),
            VerticalDivider(width: 1, color: palette.border),
            Expanded(child: currentScreen),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: palette.bg,
      extendBody: true,
      body: currentScreen,
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: VioraGlassBox(
            borderRadius: 28,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            showGlow: true,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavIconItem(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: s.navHome,
                  selected: store.currentTab == 0,
                  onTap: () => store.setTab(0),
                ),
                _NavIconItem(
                  icon: Icons.explore_outlined,
                  activeIcon: Icons.explore_rounded,
                  label: s.navExplore,
                  selected: store.currentTab == 1,
                  onTap: () => store.setTab(1),
                ),
                // Glowing AI Studio Center Action
                GestureDetector(
                  key: const Key('nav_ai_studio'),
                  onTap: () => store.setTab(2),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 15, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: VioraGradients.storyRing,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color:
                              VioraColors.electricViolet.withValues(alpha: 0.55),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.auto_awesome,
                        color: Colors.white, size: 22),
                  ),
                ),
                _NavIconItem(
                  icon: Icons.smart_display_outlined,
                  activeIcon: Icons.smart_display_rounded,
                  label: s.navReels,
                  selected: store.currentTab == 3,
                  onTap: () => store.setTab(3),
                ),
                GestureDetector(
                  key: const Key('nav_profile'),
                  onTap: () => store.setTab(4),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        VioraAvatar(
                          user: store.currentUser,
                          radius: 13,
                          showRing: store.currentTab == 4,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.navProfile,
                          style: TextStyle(
                            color: store.currentTab == 4
                                ? VioraColors.softOrchid
                                : palette.textSecondary,
                            fontSize: 10,
                            fontWeight: store.currentTab == 4
                                ? FontWeight.w800
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavIconItem extends StatelessWidget {
  const _NavIconItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.viora;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? activeIcon : icon,
              color: selected ? VioraColors.softOrchid : palette.textSecondary,
              size: 24,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: selected ? VioraColors.softOrchid : palette.textSecondary,
                fontSize: 10,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
