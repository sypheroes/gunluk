import 'package:flutter/material.dart';

import '../services/lock_service.dart';
import '../services/quick_actions_service.dart';
import '../theme/app_theme.dart';
import 'days_screen.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

/// Uygulamanın ana iskeleti: alt menü çubuğu + sekmeler.
class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  static const int _todayTab = 0;

  final GlobalKey<HomeScreenState> _homeKey = GlobalKey<HomeScreenState>();
  int _tab = _todayTab;

  @override
  void initState() {
    super.initState();
    LockController.instance.addListener(_onQuick);
    QuickActionsService.instance.addListener(_onQuick);
    QuickActionsService.instance.init();
    WidgetsBinding.instance.addPostFrameCallback((_) => _onQuick());
  }

  @override
  void dispose() {
    LockController.instance.removeListener(_onQuick);
    QuickActionsService.instance.removeListener(_onQuick);
    super.dispose();
  }

  void _select(int i) {
    if (i == _tab) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = i);
  }

  /// Arama / favoriler / günler listesinden bir güne git.
  void _openDate(DateTime d) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = _todayTab);
    _homeKey.currentState?.jumpToDate(d);
  }

  void _onQuick() {
    if (!mounted) return;
    if (LockController.instance.locked) return;
    final type = QuickActionsService.instance.consume();
    if (type == null) return;
    setState(() => _tab = _todayTab);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _homeKey.currentState?.runQuick(type);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Klavye açıkken alt menüyü gizle (yazı alanı klavyenin hemen üstünde kalsın).
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return PopScope(
      canPop: _tab == _todayTab,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) _select(_todayTab);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _tab,
          children: <Widget>[
            HomeScreen(key: _homeKey),
            DaysScreen(onOpenDate: _openDate),
            SearchScreen(onOpenDate: _openDate),
            FavoritesScreen(onOpenDate: _openDate),
            const SettingsScreen(),
          ],
        ),
        bottomNavigationBar: keyboardOpen
            ? null
            : DecoratedBox(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppTokens.border)),
                ),
                child: NavigationBar(
                  selectedIndex: _tab,
                  onDestinationSelected: _select,
                  destinations: const <NavigationDestination>[
                    NavigationDestination(
                      icon: Icon(Icons.edit_note),
                      label: 'Bugün',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.calendar_view_day),
                      label: 'Günler',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.search),
                      label: 'Ara',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.star_border),
                      selectedIcon: Icon(Icons.star),
                      label: 'Favoriler',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.settings_outlined),
                      selectedIcon: Icon(Icons.settings),
                      label: 'Ayarlar',
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
