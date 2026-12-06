import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/club_data.dart';
import '../models/announcement.dart';
import '../models/campus_models.dart';
import '../models/club_join_request.dart';
import '../services/announcement_store.dart';
import '../services/auth_service.dart';
import '../services/club_join_request_store.dart';
import '../services/club_request_store.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

class ClubScreen extends StatefulWidget {
  final AppUser user;
  final VoidCallback onLogout;
  const ClubScreen({super.key, required this.user, required this.onLogout});

  @override
  State<ClubScreen> createState() => _ClubScreenState();
}

class _ClubScreenState extends State<ClubScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _ClubAnnouncementsTab(user: widget.user),
      _ClubMembersTab(user: widget.user),
      _ClubRequestsTab(user: widget.user),
      _ClubProfileTab(user: widget.user, onLogout: widget.onLogout),
    ];
    final titles = ['Annonces du club', 'Adhésions', 'Demandes admin', 'Profil club'];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            _logos(),
            const SizedBox(width: 10),
            Expanded(child: Text(titles[_index], overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.campaign_outlined), selectedIcon: Icon(Icons.campaign), label: 'Annonces'),
          NavigationDestination(icon: Icon(Icons.group_add_outlined), selectedIcon: Icon(Icons.group_add), label: 'Adhésions'),
          NavigationDestination(icon: Icon(Icons.assignment_outlined), selectedIcon: Icon(Icons.assignment), label: 'Demandes'),
          NavigationDestination(icon: Icon(Icons.account_circle_outlined), selectedIcon: Icon(Icons.account_circle), label: 'Profil'),
        ],
      ),
    );
  }

  Widget _logos() {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      _logoBox(ClubData.fstLogoAsset),
      const SizedBox(width: 6),
      _logoBox(widget.user.clubLogoAsset),
    ]);
  }

  Widget _logoBox(String asset) {
    return Container(
      width: 38,
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE6E6E6))),
      child: asset.isEmpty ? const SizedBox() : Image.asset(asset, fit: BoxFit.contain),
    );
  }
}

class _ClubAnnouncementsTab extends StatefulWidget {
  final AppUser user;
  const _ClubAnnouncementsTab({required this.user});
  @override
  State<_ClubAnnouncementsTab> createState() => _ClubAnnouncementsTabState();
}

class _ClubAnnouncementsTabState extends State<_ClubAnnouncementsTab> {
  List<CampusAnnouncement> _items = [];
  Timer? _timer;
  @override
  void initState() { super.initState(); _load(); _timer = Timer.periodic(const Duration(seconds: 3), (_) => _load()); }
  @override
  void dispose() { _timer?.cancel(); super.dispose(); }
  Future<void> _load() async { try { final all = await AnnouncementStore.load(); if (!mounted) return; setState(() => _items = all.where((a) => a.clubId == widget.user.clubId).toList()); } catch (_) {} }
  Future<void> _openForm({CampusAnnouncement? existing}) async { final saved = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => _ClubAnnouncementForm(user: widget.user, existing: existing)); if (saved == true) _load(); }
  Future<void> _delete(CampusAnnouncement a) async { final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Supprimer l’annonce ?'), content: Text('« ${a.title} » sera supprimée.'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Supprimer'))])); if (ok == true) { await AnnouncementStore.delete(a.id); _load(); } }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _openForm(), icon: const Icon(Icons.add), label: const Text('Publier'), backgroundColor: AppColors.yellow, foregroundColor: AppColors.black),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 90), children: [
        SectionTitle(title: 'Annonces de ${widget.user.clubName}', subtitle: 'Publie, modifie ou supprime les annonces de tes événements'),
        if (_items.isEmpty) const SizedBox(height: 280, child: EmptyState(icon: Icons.campaign_outlined, title: 'Aucune annonce', message: 'Publie ta première annonce pour les étudiants.'))
        else ..._items.map((a) => Card(margin: const EdgeInsets.only(bottom: 10), child: ListTile(contentPadding: const EdgeInsets.all(12), title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Padding(padding: const EdgeInsets.only(top: 6), child: Text('${a.category}\n${a.body}', maxLines: 3, overflow: TextOverflow.ellipsis)), isThreeLine: true, trailing: PopupMenuButton<String>(onSelected: (v) => v == 'edit' ? _openForm(existing: a) : _delete(a), itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Modifier')), PopupMenuItem(value: 'delete', child: Text('Supprimer'))])))),
      ]),
    );
  }
}

class _ClubAnnouncementForm extends StatefulWidget {
  final AppUser user; final CampusAnnouncement? existing;
  const _ClubAnnouncementForm({required this.user, this.existing});
  @override State<_ClubAnnouncementForm> createState() => _ClubAnnouncementFormState();
}
class _ClubAnnouncementFormState extends State<_ClubAnnouncementForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(text: widget.existing?.title ?? '');
  late final TextEditingController _body = TextEditingController(text: widget.existing?.body ?? '');
  late String _category = widget.existing?.category ?? 'Événement club';
  @override void dispose() { _title.dispose(); _body.dispose(); super.dispose(); }
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      final e = widget.existing;
      final item = CampusAnnouncement(id: e?.id ?? 'ann-${DateTime.now().millisecondsSinceEpoch}', title: _title.text.trim(), body: _body.text.trim(), category: _category, date: e?.date ?? DateTime.now(), isImportant: false, authorName: widget.user.clubName, authorRole: 'club', clubId: widget.user.clubId);
      if (e == null) { await AnnouncementStore.add(item); } else { await AnnouncementStore.update(item); }
      if (!mounted) return; Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }
  @override
  Widget build(BuildContext context) {
    const categories = ['Événement club', 'Formation', 'Compétition', 'Atelier', 'Annonce'];
    return Padding(padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 16), child: Form(key: _formKey, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(widget.existing == null ? 'Publier une annonce' : 'Modifier l’annonce', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      const SizedBox(height: 14),
      TextFormField(controller: _title, decoration: const InputDecoration(labelText: 'Titre'), validator: (v) => (v == null || v.trim().length < 3) ? 'Titre trop court' : null),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(value: _category, decoration: const InputDecoration(labelText: 'Catégorie'), items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(), onChanged: (v) => setState(() => _category = v ?? _category)),
      const SizedBox(height: 12),
      TextFormField(controller: _body, maxLines: 4, decoration: const InputDecoration(labelText: 'Détails'), validator: (v) => (v == null || v.trim().length < 10) ? 'Ajoute plus de détails' : null),
      const SizedBox(height: 14),
      FilledButton(onPressed: _save, child: Text(widget.existing == null ? 'Publier' : 'Enregistrer')),
    ])));
  }
}

// ---- Membership requests from students ----
class _ClubMembersTab extends StatefulWidget {
  final AppUser user; const _ClubMembersTab({required this.user});
  @override State<_ClubMembersTab> createState() => _ClubMembersTabState();
}
class _ClubMembersTabState extends State<_ClubMembersTab> {
  List<ClubJoinRequest> _items = [];
  Timer? _timer;
  @override void initState() { super.initState(); _load(); _timer = Timer.periodic(const Duration(seconds: 3), (_) => _load()); }
  @override void dispose() { _timer?.cancel(); super.dispose(); }
  Future<void> _load() async { try { final all = await ClubJoinRequestStore.loadForClub(widget.user.clubId); if (!mounted) return; setState(() => _items = all); } catch (_) {} }
  Future<void> _setStatus(ClubJoinRequest r, String status) async { await ClubJoinRequestStore.updateStatus(r.id, status); _load(); }
  @override
  Widget build(BuildContext context) {
    final pending = _items.where((r) => r.status == 'pending').toList();
    final others = _items.where((r) => r.status != 'pending').toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      SectionTitle(title: "Demandes d'adhésion", subtitle: "Acceptez ou refusez les étudiants qui veulent rejoindre ${widget.user.clubName}"),
      if (_items.isEmpty) const SizedBox(height: 240, child: EmptyState(icon: Icons.group_add_outlined, title: 'Aucune demande', message: "Les demandes d'adhésion des étudiants apparaîtront ici."))
      else ...[
        if (pending.isNotEmpty) const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('En attente', style: TextStyle(fontWeight: FontWeight.w800))),
        ...pending.map((r) => Card(margin: const EdgeInsets.only(bottom: 10), child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title: Text(r.studentName, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(r.studentEmail),
          trailing: Wrap(spacing: 6, children: [
            IconButton(onPressed: () => _setStatus(r, 'rejected'), icon: const Icon(Icons.close, color: AppColors.danger), tooltip: 'Refuser'),
            IconButton(onPressed: () => _setStatus(r, 'approved'), icon: const Icon(Icons.check_circle, color: AppColors.success), tooltip: 'Accepter'),
          ]),
        ))),
        if (others.isNotEmpty) const Padding(padding: EdgeInsets.only(top: 8, bottom: 8), child: Text('Historique', style: TextStyle(fontWeight: FontWeight.w800))),
        ...others.map((r) => Card(margin: const EdgeInsets.only(bottom: 8), child: ListTile(
          leading: Icon(r.status == 'approved' ? Icons.check_circle : Icons.cancel, color: r.status == 'approved' ? AppColors.success : AppColors.danger),
          title: Text(r.studentName),
          subtitle: Text(r.studentEmail),
          trailing: Text(r.status == 'approved' ? 'Accepté' : 'Refusé', style: TextStyle(color: r.status == 'approved' ? AppColors.success : AppColors.danger, fontWeight: FontWeight.w700)),
        ))),
      ]
    ]);
  }
}

// ---- Requests to admin (existing) ----
class _ClubRequestsTab extends StatefulWidget { final AppUser user; const _ClubRequestsTab({required this.user}); @override State<_ClubRequestsTab> createState() => _ClubRequestsTabState(); }
class _ClubRequestsTabState extends State<_ClubRequestsTab> {
  List _items = []; Timer? _timer;
  @override void initState() { super.initState(); _load(); _timer = Timer.periodic(const Duration(seconds: 3), (_) => _load()); }
  @override void dispose() { _timer?.cancel(); super.dispose(); }
  Future<void> _load() async { try { final all = await ClubRequestStore.load(); if (!mounted) return; setState(() => _items = all.where((r) => r.clubId == widget.user.clubId).toList()); } catch (_) {} }
  Future<void> _openForm() async { final saved = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => _RequestForm(user: widget.user)); if (saved == true) _load(); }
  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: Colors.transparent, floatingActionButton: FloatingActionButton.extended(onPressed: _openForm, icon: const Icon(Icons.add), label: const Text('Nouvelle demande'), backgroundColor: AppColors.blue, foregroundColor: Colors.white), body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 90), children: [
      const SectionTitle(title: 'Demandes à l’administration', subtitle: 'Formation, événement, compétition... et suivi de la réponse'),
      if (_items.isEmpty) const SizedBox(height: 280, child: EmptyState(icon: Icons.assignment_outlined, title: 'Aucune demande', message: 'Envoie une demande à l’administration.'))
      else ..._items.map((r) => _requestCard(r)),
    ]));
  }
  Widget _requestCard(dynamic r) {
    final df = DateFormat('d MMM yyyy, HH:mm', 'fr_FR');
    Color color; String label; switch (r.status) { case 'approved': color = AppColors.success; label = 'Acceptée'; break; case 'rejected': color = AppColors.danger; label = 'Refusée'; break; default: color = const Color(0xFFF59E0B); label = 'En attente'; }
    return Card(margin: const EdgeInsets.only(bottom: 10), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [StatusChip(label: r.type, color: AppColors.blue), const SizedBox(width: 8), StatusChip(label: label, color: color)]),
      const SizedBox(height: 10), Text(r.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)), const SizedBox(height: 4), Text(r.description, style: const TextStyle(color: AppColors.muted)), const SizedBox(height: 6), Text('Date souhaitée : ${r.date} • ${df.format(r.createdAt)}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      if (r.adminNote.isNotEmpty) ...[const SizedBox(height: 8), Container(width: double.infinity, padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)), child: Text('Réponse admin : ${r.adminNote}', style: TextStyle(color: color, fontSize: 13)))]
    ])));
  }
}
class _RequestForm extends StatefulWidget { final AppUser user; const _RequestForm({required this.user}); @override State<_RequestForm> createState() => _RequestFormState(); }
class _RequestFormState extends State<_RequestForm> {
  final _formKey = GlobalKey<FormState>(); final _title = TextEditingController(); final _desc = TextEditingController(); final _date = TextEditingController(); String _type = 'Événement';
  @override void dispose() { _title.dispose(); _desc.dispose(); _date.dispose(); super.dispose(); }
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      final req = ClubRequest(id: 'req-${DateTime.now().millisecondsSinceEpoch}', clubId: widget.user.clubId, clubName: widget.user.clubName, type: _type, title: _title.text.trim(), description: _desc.text.trim(), date: _date.text.trim(), status: 'pending', createdAt: DateTime.now());
      await ClubRequestStore.add(req);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur envoi demande: $e')));
    }
  }
  @override
  Widget build(BuildContext context) {
    const types = ['Formation', 'Événement', 'Compétition', 'Atelier', 'Autre'];
    return Padding(padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 16), child: Form(key: _formKey, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Demande à l’administration', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)), const SizedBox(height: 14),
      DropdownButtonFormField<String>(value: _type, decoration: const InputDecoration(labelText: 'Type'), items: types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(), onChanged: (v) => setState(() => _type = v ?? _type)),
      const SizedBox(height: 12), TextFormField(controller: _title, decoration: const InputDecoration(labelText: 'Titre'), validator: (v) => (v == null || v.trim().length < 3) ? 'Titre requis' : null),
      const SizedBox(height: 12), TextFormField(controller: _date, decoration: const InputDecoration(labelText: 'Date / créneau souhaité', hintText: 'Ex: 20/12/2026 14:00'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Date requise' : null),
      const SizedBox(height: 12), TextFormField(controller: _desc, maxLines: 4, decoration: const InputDecoration(labelText: 'Description / besoins'), validator: (v) => (v == null || v.trim().length < 10) ? 'Ajoute plus de détails' : null),
      const SizedBox(height: 14), FilledButton(onPressed: _save, child: const Text('Envoyer la demande')),
    ]))));
  }
}

class _ClubProfileTab extends StatelessWidget { final AppUser user; final VoidCallback onLogout; const _ClubProfileTab({required this.user, required this.onLogout}); @override Widget build(BuildContext context) { return ListView(padding: const EdgeInsets.all(16), children: [Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(children: [if (user.clubLogoAsset.isNotEmpty) Container(width: 90, height: 90, padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFEAEAEA))), child: Image.asset(user.clubLogoAsset, fit: BoxFit.contain)), const SizedBox(height: 12), Text(user.clubName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)), const SizedBox(height: 4), Text(user.email, style: const TextStyle(color: AppColors.muted)), const SizedBox(height: 8), const StatusChip(label: 'Espace Club', color: AppColors.blue)]))), const SizedBox(height: 16), OutlinedButton.icon(onPressed: onLogout, icon: const Icon(Icons.logout), label: const Text('Se déconnecter'), style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, padding: const EdgeInsets.symmetric(vertical: 14)))]); } }
