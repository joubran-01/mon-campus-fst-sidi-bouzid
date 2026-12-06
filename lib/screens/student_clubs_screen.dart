import 'dart:async';
import 'package:flutter/material.dart';
import '../data/club_data.dart';
import '../models/campus_models.dart';
import '../models/announcement.dart';
import '../models/club_join_request.dart';
import '../services/announcement_store.dart';
import '../services/auth_service.dart';
import '../services/club_join_request_store.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

class StudentClubsScreen extends StatefulWidget {
  final AppUser user;
  const StudentClubsScreen({super.key, required this.user});
  @override
  State<StudentClubsScreen> createState() => _StudentClubsScreenState();
}

class _StudentClubsScreenState extends State<StudentClubsScreen> {
  List<ClubJoinRequest> _myRequests = [];
  List<CampusAnnouncement> _announcements = [];
  bool _loading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    try {
      final reqs = await ClubJoinRequestStore.loadForStudent(widget.user.email);
      final anns = await AnnouncementStore.load();
      if (!mounted) return;
      setState(() {
        _myRequests = reqs;
        _announcements = anns.where((a) => a.authorRole == 'club').toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  ClubJoinRequest? _requestFor(String clubId) {
    for (final r in _myRequests) {
      if (r.clubId == clubId) return r;
    }
    return null;
  }

  Future<void> _joinClub(String clubId, String clubName) async {
    final existing = _requestFor(clubId);
    if (existing != null && existing.status != 'rejected') return;
    final req = ClubJoinRequest(
      id: 'jr-${DateTime.now().millisecondsSinceEpoch}-${widget.user.email.hashCode}',
      studentEmail: widget.user.email.toLowerCase(),
      studentName: widget.user.name,
      clubId: clubId,
      clubName: clubName,
      status: 'pending',
      createdAt: DateTime.now(),
    );
    try {
      await ClubJoinRequestStore.add(req);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Demande envoy?e ? $clubName')));
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final approvedClubIds = _myRequests.where((r) => r.status == 'approved').map((r) => r.clubId).toSet();
    final visibleAnns = _announcements.where((a) => approvedClubIds.contains(a.clubId)).toList();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionTitle(title: 'Clubs FST', subtitle: 'Rejoignez un club pour voir ses annonces et activités'),
          ...ClubData.clubs.map((c) => _clubCard(c)),
          const SizedBox(height: 18),
          const SectionTitle(title: 'Annonces de mes clubs', subtitle: 'Visible après acceptation de votre demande'),
          if (approvedClubIds.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(16), child: Text("Vous n'êtes membre d'aucun club pour le moment. Envoyez une demande ci-dessus.")))
          else if (visibleAnns.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Aucune annonce publiée par vos clubs pour le moment.')))
          else
            ...visibleAnns.map((a) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: AppColors.yellow.withValues(alpha: 0.4), child: const Icon(Icons.campaign, color: AppColors.black)),
                    title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${a.authorName} • ${a.category}\n${a.body}', maxLines: 3, overflow: TextOverflow.ellipsis),
                    isThreeLine: true,
                  ),
                )),
        ],
      ),
    );
  }

  Widget _clubCard(Club club) {
    final req = _requestFor(club.id);
    final status = req?.status;
    String btnLabel;
    bool enabled;
    if (status == 'approved') { btnLabel = 'Membre ✓'; enabled = false; }
    else if (status == 'pending') { btnLabel = 'Demande envoyée'; enabled = false; }
    else if (status == 'rejected') { btnLabel = 'Redemander'; enabled = true; }
    else { btnLabel = 'Rejoindre'; enabled = true; }

    Color chipColor = status == 'approved' ? AppColors.success : status == 'pending' ? AppColors.blue : status == 'rejected' ? AppColors.danger : AppColors.muted;
    String chipText = status == 'approved' ? 'Accepté' : status == 'pending' ? 'En attente' : status == 'rejected' ? 'Refusé' : 'Non membre';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(width: 52, height: 52, padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFEAEAEA))), child: Image.asset(club.logoAsset, fit: BoxFit.contain)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(club.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                Text(club.description, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                const SizedBox(height: 6),
                Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: chipColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)), child: Text(chipText, style: TextStyle(color: chipColor, fontSize: 11, fontWeight: FontWeight.w700))),
              ]),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: enabled ? () => _joinClub(club.id, club.name) : null,
              style: FilledButton.styleFrom(backgroundColor: AppColors.black, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
              child: Text(btnLabel, style: const TextStyle(fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }
}
