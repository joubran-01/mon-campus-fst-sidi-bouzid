import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/announcement.dart';
import '../services/announcement_store.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

class AnnouncementsScreen extends StatefulWidget {
  final AppUser? user;
  const AnnouncementsScreen({super.key, this.user});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  List<CampusAnnouncement> _items = [];
  bool _loading = true;
  Timer? _timer;

  bool get _canPublish {
    final r = widget.user?.role;
    return r == 'admin' || r == 'club';
  }

  bool _canEdit(CampusAnnouncement a) {
    final u = widget.user;
    if (u == null) return false;
    if (u.isAdmin) return true;
    return u.isClub && a.clubId == u.clubId && a.authorRole == 'club';
  }

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    try {
      final items = await AnnouncementStore.load();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _openForm({CampusAnnouncement? existing}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AnnouncementForm(user: widget.user!, existing: existing),
    );
    if (saved == true) _load();
  }

  Future<void> _delete(CampusAnnouncement a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer l’annonce ?'),
        content: Text('« ${a.title} » sera supprimée.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok == true) {
      await AnnouncementStore.delete(a.id);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: _canPublish
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add),
              label: const Text('Publier'),
              backgroundColor: AppColors.yellow,
              foregroundColor: AppColors.black,
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
          children: [
            const SectionTitle(
              title: 'Annonces du campus',
              subtitle: 'Infos importantes, événements clubs, examens et administration',
            ),
            if (_items.isEmpty)
              const SizedBox(
                height: 300,
                child: EmptyState(
                  icon: Icons.campaign_outlined,
                  title: 'Aucune annonce',
                  message: 'Les annonces du campus apparaîtront ici.',
                ),
              )
            else
              ..._items.map((a) => _AnnouncementCard(
                    announcement: a,
                    canEdit: _canEdit(a),
                    onEdit: () => _openForm(existing: a),
                    onDelete: () => _delete(a),
                  )),
          ],
        ),
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  final CampusAnnouncement announcement;
  final bool canEdit;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const _AnnouncementCard({
    required this.announcement,
    required this.canEdit,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final a = announcement;
    final df = DateFormat('d MMM, HH:mm', 'fr_FR');
    final color = a.isImportant ? AppColors.pink : AppColors.blue;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusChip(label: a.category, color: color),
                  const SizedBox(width: 8),
                  if (a.isImportant)
                    const StatusChip(label: 'Important', color: AppColors.danger),
                  const Spacer(),
                  if (canEdit)
                    PopupMenuButton<String>(
                      onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Modifier')),
                        PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(a.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(a.body, style: const TextStyle(color: AppColors.black, height: 1.35)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(a.authorRole == 'club' ? Icons.groups_2_outlined : Icons.campaign_outlined,
                      size: 14, color: AppColors.muted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text('${a.authorName} • ${df.format(a.date)}',
                        style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnnouncementForm extends StatefulWidget {
  final AppUser user;
  final CampusAnnouncement? existing;
  const _AnnouncementForm({required this.user, this.existing});

  @override
  State<_AnnouncementForm> createState() => _AnnouncementFormState();
}

class _AnnouncementFormState extends State<_AnnouncementForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _body;
  late String _category;
  late bool _important;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _body = TextEditingController(text: e?.body ?? '');
    _category = e?.category ?? (widget.user.isClub ? 'Événement club' : 'Campus');
    _important = e?.isImportant ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      final now = DateTime.now();
      final e = widget.existing;
      final item = CampusAnnouncement(
        id: e?.id ?? 'ann-${now.millisecondsSinceEpoch}',
        title: _title.text.trim(),
        body: _body.text.trim(),
        category: _category,
        date: e?.date ?? now,
        isImportant: _important,
        authorName: e?.authorName ?? (widget.user.isClub ? widget.user.clubName : widget.user.name),
        authorRole: e?.authorRole ?? widget.user.role,
        clubId: e?.clubId ?? widget.user.clubId,
      );
      if (e == null) {
        await AnnouncementStore.add(item);
      } else {
        await AnnouncementStore.update(item.copyWith(
          title: item.title, body: item.body, category: item.category, isImportant: item.isImportant,
        ));
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.user.isClub
        ? const ['Événement club', 'Formation', 'Compétition', 'Atelier', 'Annonce']
        : const ['Campus', 'Examens', 'Administration', 'Clubs', 'Événement'];
    return Padding(
      padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 16),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.existing == null ? 'Nouvelle annonce' : 'Modifier l’annonce',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 14),
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(labelText: 'Titre'),
                validator: (v) => (v == null || v.trim().length < 3) ? 'Titre trop court' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: categories.contains(_category) ? _category : categories.first,
                decoration: const InputDecoration(labelText: 'Catégorie'),
                items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _category = v ?? _category),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _body,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Contenu', alignLabelWithHint: true),
                validator: (v) => (v == null || v.trim().length < 10) ? 'Ajoute plus de détails' : null,
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Marquer comme important'),
                value: _important,
                onChanged: (v) => setState(() => _important = v),
              ),
              const SizedBox(height: 8),
              FilledButton(onPressed: _save, child: Text(widget.existing == null ? 'Publier' : 'Enregistrer')),
            ],
          ),
        ),
      ),
    );
  }
}
