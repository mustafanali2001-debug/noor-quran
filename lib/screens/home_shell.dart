import 'package:flutter/material.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'athkar_tasbih_screen.dart';
import 'bookmarks_wird_screen.dart';
import 'prayer_qibla_screen.dart';
import 'surah_list_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;

  static const _titles = [
    'نور — المصحف الشريف',
    'الأذكار والسبحة',
    'مواقيت الصلاة والقبلة',
    'المرجعيات والورد',
  ];

  final _pages = const [
    SurahListScreen(),
    AthkarTasbihScreen(),
    PrayerQiblaScreen(),
    BookmarksWirdScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final settings = SettingsService.instance;
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        final colors = AppThemeColors.of(settings.themeMode);

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _titles[_tabIndex],
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                Text(
                  'تطبيق حلال خالٍ تماماً من الإعلانات',
                  style: TextStyle(fontSize: 11, color: colors.textSecondary),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'تبديل السمة',
                icon: Icon(
                  settings.themeMode == AppThemeMode.dark
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
                onPressed: () {
                  final next = AppThemeMode.values[
                      (settings.themeMode.index + 1) % AppThemeMode.values.length];
                  settings.setThemeMode(next);
                },
              ),
            ],
          ),
          body: IndexedStack(
            index: _tabIndex,
            children: _pages,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            onDestinationSelected: (i) => setState(() => _tabIndex = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book_rounded),
                label: 'المصحف',
              ),
              NavigationDestination(
                icon: Icon(Icons.auto_awesome_outlined),
                selectedIcon: Icon(Icons.auto_awesome_rounded),
                label: 'الأذكار',
              ),
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore_rounded),
                label: 'الصلاة',
              ),
              NavigationDestination(
                icon: Icon(Icons.bookmarks_outlined),
                selectedIcon: Icon(Icons.bookmarks_rounded),
                label: 'الورد',
              ),
            ],
          ),
        );
      },
    );
  }
}
