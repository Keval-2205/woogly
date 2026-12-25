import 'package:material_ui/material_ui.dart';

import '../service/api_service.dart';
import 'directory.dart';
import 'profile.dart';

/// Main screen after login: bottom bar on phones, side rail on wide screens.
class Home extends StatefulWidget {
  final String name, email, userId;
  const Home({
    super.key,
    required this.name,
    required this.email,
    this.userId = '',
  });

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int index = 0;
  int profileVersion = 0; // reload the profile each time its tab is opened

  void select(int i) => setState(() {
    if (i == 1 && index != 1) profileVersion++;
    index = i;
  });

  void logout() {
    ApiService.logout();
    Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final logoutButton = IconButton(
      tooltip: 'Logout',
      icon: const Icon(Icons.logout),
      onPressed: logout,
    );

    final pages = IndexedStack(
      index: index,
      children: [
        DirectoryScreen(
          currentUserId: widget.userId,
          actions: [logoutButton],
        ),
        ProfileScreen(
          key: ValueKey(profileVersion),
          id: widget.userId,
          currentUserId: widget.userId,
          actions: [logoutButton],
        ),
      ],
    );

    return Scaffold(
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: select,
                  labelType: NavigationRailLabelType.all,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.people_outline),
                      selectedIcon: Icon(Icons.people),
                      label: Text('Directory'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.person_outline),
                      selectedIcon: Icon(Icons.person),
                      label: Text('My Profile'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: pages),
              ],
            )
          : pages,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: index,
              onDestinationSelected: select,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(Icons.people),
                  label: 'Directory',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'My Profile',
                ),
              ],
            ),
    );
  }
}
