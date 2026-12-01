import 'package:flutter/material.dart';

import '../../data/push.dart';
import '../../models/app_user.dart';
import '../../widgets/profile_menu.dart';
import 'announcements_screen.dart';
import 'members_screen.dart';
import 'services_screen.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({super.key, required this.user});

  final AppUser user;

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    Push.unsubscribeAll();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(const ['Services', 'Posts', 'Members'][_index]),
        actions: [ProfileMenu(user: widget.user)],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          const ServicesScreen(),
          AnnouncementsScreen(author: widget.user.name),
          const MembersScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note),
            label: 'Services',
          ),
          NavigationDestination(
            icon: Icon(Icons.campaign_outlined),
            selectedIcon: Icon(Icons.campaign),
            label: 'Posts',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Members',
          ),
        ],
      ),
    );
  }
}
