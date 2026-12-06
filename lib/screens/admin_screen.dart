import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/club_data.dart';
import '../data/schedule_data.dart';
import '../models/announcement.dart';
import '../models/campus_models.dart';
import '../models/schedule_models.dart';
import '../services/announcement_store.dart';
import '../services/auth_service.dart';
import '../services/club_request_store.dart';
import '../services/room_store.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'announcements_screen.dart';
import 'schedule_screen.dart';

class AdminScreen extends StatefulWidget {
  final AppUser user;
  final VoidCallback onLogout;

  const AdminScreen({super.key, required this.user, required this.onLogout});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _AdminHomeTab(user: widget.user),
      AnnouncementsScreen(user: widget.user),
      _AdminRoomsTab(),
      _AdminRequestsTab(),
    ];
    final titles = ['Administration', 'Annonces', 'Salles', 'Demandes clubs'];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(children: [
          Container(width: 38, height: 38, padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE6E6E6))), child: Image.asset(ClubData.fstLogoAsset, fit: BoxFit.contain)),
          const SizedBox(width: 10),
          Expanded(child: Text(titles[_index], overflow: TextOverflow.ellipsis)),
        ]),
        actions: [
          IconButton(tooltip: 'Se déconnecter', onPressed: widget.onLogout, icon: const Icon(Icons.logout)),
          const SizedBox(width: 4),
        ],
      ),
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Accueil'),
          NavigationDestination(icon: Icon(Icons.campaign_outlined), selectedIcon: Icon(Icons.campaign), label: 'Annonces'),
          NavigationDestination(icon: Icon(Icons.meeting_room_outlined), selectedIcon: Icon(Icons.meeting_room), label: 'Salles'),
          NavigationDestination(icon: Icon(Icons.inbox_outlined), selectedIcon: Icon(Icons.inbox), label: 'Demandes'),
        ],
      ),
    );
  }
}

class _AdminHomeTab extends StatefulWidget {
  final AppUser user;
  const _AdminHomeTab({required this.user});
  @override
  State<_AdminHomeTab> createState() => _AdminHomeTabState();
}

class _AdminHomeTabState extends State<_AdminHomeTab> {
  List<CampusAnnouncement> _announcements = [];
  List<ClubRequest> _requests = [];
  Timer? _timer;

  @override
  void initState() { super.initState(); _load(); _timer = Timer.periodic(const Duration(seconds: 3), (_) => _load()); }
  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  Future<void> _load() async {
    try {
      final a = await AnnouncementStore.load();
      final r = await ClubRequestStore.load();
      if (!mounted) return;
      setState(() { _announcements = a; _requests = r; });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final totalSessions = ScheduleData.groups.fold<int>(0, (sum, g) => sum + g.courses.length);
    final pending = _requests.where((r) => r.status == 'pending').length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionTitle(title: 'Bonjour, ${widget.user.name}', subtitle: 'Espace administration • emplois du temps, annonces, salles, demandes clubs'),
        Row(children: [
          Expanded(child: _StatCard(label: 'Classes', value: '${ScheduleData.groups.length}', icon: Icons.groups_outlined, color: AppColors.blue)),
          const SizedBox(width: 10),
          Expanded(child: _StatCard(label: 'Séances', value: '$totalSessions', icon: Icons.calendar_month_outlined, color: AppColors.pink)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _StatCard(label: 'Annonces', value: '${_announcements.length}', icon: Icons.campaign_outlined, color: AppColors.success)),
          const SizedBox(width: 10),
          Expanded(child: _StatCard(label: 'Demandes', value: '$pending en attente', icon: Icons.inbox_outlined, color: const Color(0xFFF59E0B))),
        ]),
        const SizedBox(height: 22),
        const SectionTitle(title: 'Emplois du temps par classe', subtitle: 'Planning officiel (28 classes, 690 séances)'),
        ...ScheduleData.groups.map((g) => _groupTile(context, g)),
      ],
    );
  }

  Widget _groupTile(BuildContext context, GroupSchedule group) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          leading: CircleAvatar(backgroundColor: AppColors.yellow.withValues(alpha: 0.4), child: Text(group.name.substring(0, 1).toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.black))),
          title: Text(group.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${group.courses.length} séances • Semestre 1'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: Text(group.name)), body: ScheduleScreen(group: group, showReminders: false)))),
        ),
      ),
    );
  }
}

class _AdminRoomsTab extends StatefulWidget {
  @override
  State<_AdminRoomsTab> createState() => _AdminRoomsTabState();
}

class _AdminRoomsTabState extends State<_AdminRoomsTab> {
  List<CampusRoom> _rooms = [];
  Timer? _timer;
  @override
  void initState() { super.initState(); _load(); _timer = Timer.periodic(const Duration(seconds: 3), (_) => _load()); }
  @override
  void dispose() { _timer?.cancel(); super.dispose(); }
  Future<void> _load() async { try { final r = await RoomStore.load(); if (!mounted) return; setState(() => _rooms = r); } catch (_) {} }

    Future<void> _toggle(CampusRoom room) async {
    try {
      final updated = room.copyWith(isFree: !room.isFree, nextSlot: !room.isFree ? 'Libre maintenant' : 'Occup?e (mise ? jour admin)');
      await RoomStore.updateRoom(updated);
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SectionTitle(title: 'Gestion des salles', subtitle: 'Seule l’administration peut modifier la disponibilité'),
        ..._rooms.map((room) {
          final free = room.isFree;
          final color = free ? AppColors.success : AppColors.danger;
          return Card(margin: const EdgeInsets.only(bottom: 10), child: ListTile(
            leading: Icon(Icons.meeting_room, color: color),
            title: Text('Salle ${room.name} • ${room.building}'),
            subtitle: Text('${room.capacity} places • ${room.nextSlot}'),
            trailing: TextButton(onPressed: () => _toggle(room), child: Text(free ? 'Occuper' : 'Libérer')),
          ));
        }),
      ],
    );
  }
}

class _AdminRequestsTab extends StatefulWidget {
  @override
  State<_AdminRequestsTab> createState() => _AdminRequestsTabState();
}

class _AdminRequestsTabState extends State<_AdminRequestsTab> {
  List<ClubRequest> _items = [];
  Timer? _timer;
  @override
  void initState() { super.initState(); _load(); _timer = Timer.periodic(const Duration(seconds: 3), (_) => _load()); }
  @override
  void dispose() { _timer?.cancel(); super.dispose(); }
  Future<void> _load() async { try { final r = await ClubRequestStore.load(); if (!mounted) return; setState(() => _items = r); } catch (_) {} }

  Future<void> _respond(ClubRequest r, String status) async {
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(status == 'approved' ? 'Accepter la demande ?' : 'Refuser la demande ?'),
        content: TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Note / réponse (optionnel)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(status == 'approved' ? 'Accepter' : 'Refuser')),
        ],
      ),
    );
    if (ok == true) {
      await ClubRequestStore.updateStatus(r.id, status, noteCtrl.text.trim());
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('d MMM yyyy, HH:mm', 'fr_FR');
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SectionTitle(title: 'Demandes des clubs', subtitle: 'Accepter ou refuser les demandes de formation/événement/compétition'),
        if (_items.isEmpty)
          const SizedBox(height: 280, child: EmptyState(icon: Icons.inbox_outlined, title: 'Aucune demande', message: 'Les demandes des clubs apparaîtront ici.'))
        else
          ..._items.map((r) {
            final color = r.status == 'approved' ? AppColors.success : r.status == 'rejected' ? AppColors.danger : const Color(0xFFF59E0B);
            final label = r.status == 'approved' ? 'Acceptée' : r.status == 'rejected' ? 'Refusée' : 'En attente';
            return Card(margin: const EdgeInsets.only(bottom: 10), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [StatusChip(label: r.clubName, color: AppColors.blue), const SizedBox(width: 8), StatusChip(label: r.type, color: AppColors.pink), const Spacer(), StatusChip(label: label, color: color)]),
              const SizedBox(height: 10),
              Text(r.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 4),
              Text(r.description, style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 4),
              Text('Créneau souhaité : ${r.date} • ${df.format(r.createdAt)}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              if (r.status == 'pending') ...[
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: OutlinedButton(onPressed: () => _respond(r, 'rejected'), child: const Text('Refuser'))),
                  const SizedBox(width: 10),
                  Expanded(child: FilledButton(onPressed: () => _respond(r, 'approved'), child: const Text('Accepter'))),
                ]),
              ] else if (r.adminNote.isNotEmpty)
                Padding(padding: const EdgeInsets.only(top: 8), child: Text('Réponse : ${r.adminNote}', style: TextStyle(color: color))),
            ])));
          }),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatCard({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        ]),
      ),
    );
  }
}
