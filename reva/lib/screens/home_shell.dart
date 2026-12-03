import 'package:flutter/material.dart';
import '../services/admin_config.dart';
import '../services/auth_service.dart';
import '../services/content_service.dart';
import '../theme/reva_theme.dart';
import 'admin_upload_screen.dart';
import 'community_screen.dart';
import 'discovery_screen.dart';
import 'healing_screen.dart';
import 'saved_screen.dart';
import 'settings_screen.dart';

/// Replace with your actual Facebook Page URL.
const String kFacebookPageUrl = 'https://facebook.com/yourrevapage';

/// Main bottom-nav shell wiring together all tabs. This replaces the
/// Milestone 2 placeholder body of HomeShell with the real feed/community/
/// saved/settings screens, plus the admin-only upload FAB.
class MainNavScaffold extends StatefulWidget {
  const MainNavScaffold({super.key, required this.authService});

  final AuthService authService;

  @override
  State<MainNavScaffold> createState() => _MainNavScaffoldState();
}

class _MainNavScaffoldState extends State<MainNavScaffold> {
  int _index = 0;
  final _contentService = ContentService();

  @override
  Widget build(BuildContext context) {
    final uid = widget.authService.currentUser?.uid;
    final isAdmin = AdminConfig.isAdmin(uid);

    final screens = [
      DiscoveryScreen(contentService: _contentService),
      HealingScreen(contentService: _contentService),
      const CommunityScreen(facebookPageUrl: kFacebookPageUrl),
      SavedScreen(),
      SettingsScreen(authService: widget.authService),
    ];

    return Scaffold(
      backgroundColor: RevaTheme.background,
      appBar: AppBar(
        title: const Text(
          'REVA',
          style: TextStyle(
            color: RevaTheme.navy,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: 3,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: RevaTheme.border),
        ),
      ),
      // Only the visible tab runs its animations.
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < screens.length; i++)
            TickerMode(enabled: i == _index, child: screens[i]),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton(
              backgroundColor: RevaTheme.primary,
              foregroundColor: Colors.white,
              tooltip: 'Upload content (admin)',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AdminUploadScreen()),
              ),
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Discovery',
          ),
          NavigationDestination(
            icon: Icon(Icons.spa_outlined),
            selectedIcon: Icon(Icons.spa),
            label: 'Healing',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Community',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_outline),
            selectedIcon: Icon(Icons.bookmark),
            label: 'Saved',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
