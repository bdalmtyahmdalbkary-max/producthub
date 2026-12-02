import 'package:flutter/material.dart';

import '../providers/auth_scope.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

/// Bottom navigation shell shown after login: Home / Favorites / Profile.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  static const List<String> _titles = ['ProductHub', 'Favorites', 'Profile'];

  final GlobalKey<FavoritesScreenState> _favoritesKey =
      GlobalKey<FavoritesScreenState>();

  int _index = 0;
  bool _redirecting = false;

  final GlobalKey<HomeScreenState> _homeKey = GlobalKey<HomeScreenState>();

  void _onTabSelected(int index) {
    setState(() => _index = index);

    // Home and Favorites share the same server state: refresh on focus so
    // both tabs always show the same favorite flags.
    if (index == 1) _favoritesKey.currentState?.reload();
    if (index == 0) _homeKey.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);

    // A revoked/expired token forces the user back to Login (once per session).
    if (!auth.isAuthenticated && !_redirecting) {
      _redirecting = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          if (_index == 2)
            IconButton(
              tooltip: 'Refresh profile',
              icon: const Icon(Icons.refresh),
              onPressed: auth.refreshProfile,
            ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(key: _homeKey),
          FavoritesScreen(key: _favoritesKey),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _onTabSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Favorites',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}