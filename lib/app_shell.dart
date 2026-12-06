import 'package:flutter/material.dart';
import 'data/club_data.dart';
import 'data/schedule_data.dart';
import 'services/auth_service.dart';
import 'screens/schedule_screen.dart';
import 'screens/announcements_screen.dart';
import 'screens/rooms_screen.dart';
import 'screens/assistant_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/student_clubs_screen.dart';

class AppShell extends StatefulWidget {
  final AppUser user;
  final VoidCallback onLogout;

  const AppShell({super.key, required this.user, required this.onLogout});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  late final List<Widget> _pages;

  final _titles = const [
    'Mon Campus',
    'Annonces',
    'Clubs',
    'Salles libres',
    'Assistant',
  ];

  @override
  void initState() {
    super.initState();
    final group =
        ScheduleData.byId(widget.user.groupId) ?? ScheduleData.groups.first;
    _pages = [
      ScheduleScreen(group: group),
      AnnouncementsScreen(user: widget.user),
      StudentClubsScreen(user: widget.user),
      RoomsScreen(canManage: widget.user.isAdmin),
      AssistantScreen(user: widget.user),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            _brandMark(),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _titles[_index],
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Profil',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ProfilePage(
                    user: user,
                    onLogout: widget.onLogout,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.person_outline),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today),
            label: 'Planning',
          ),
          NavigationDestination(
            icon: Icon(Icons.campaign_outlined),
            selectedIcon: Icon(Icons.campaign),
            label: 'Annonces',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Clubs',
          ),
          NavigationDestination(
            icon: Icon(Icons.meeting_room_outlined),
            selectedIcon: Icon(Icons.meeting_room),
            label: 'Salles',
          ),
          NavigationDestination(
            icon: Icon(Icons.smart_toy_outlined),
            selectedIcon: Icon(Icons.smart_toy),
            label: 'Assistant',
          ),
        ],
      ),
    );
  }

  Widget _brandMark() {
    final isClub = widget.user.isClub;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 38,
          height: 38,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE6E6E6)),
          ),
          child: Image.asset(ClubData.fstLogoAsset, fit: BoxFit.contain),
        ),
        if (isClub && widget.user.clubLogoAsset.isNotEmpty) ...[
          const SizedBox(width: 6),
          Container(
            width: 38,
            height: 38,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE6E6E6)),
            ),
            child: Image.asset(widget.user.clubLogoAsset, fit: BoxFit.contain),
          ),
        ],
      ],
    );
  }
}

class ProfilePage extends StatelessWidget {
  final AppUser user;
  final VoidCallback onLogout;

  const ProfilePage({super.key, required this.user, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ProfileScreen(user: user, onLogout: onLogout),
    );
  }
}
