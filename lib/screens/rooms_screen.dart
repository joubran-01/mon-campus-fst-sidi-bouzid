import 'dart:async';
import 'package:flutter/material.dart';
import '../models/campus_models.dart';
import '../services/room_store.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

class RoomsScreen extends StatefulWidget {
  final bool canManage;
  const RoomsScreen({super.key, this.canManage = false});

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  List<CampusRoom> _rooms = [];
  bool _onlyFree = false;
  bool _loading = true;
  Timer? _timer;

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
      final rooms = await RoomStore.load();
      if (!mounted) return;
      setState(() {
        _rooms = rooms;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

    Future<void> _toggle(CampusRoom room) async {
    try {
      final updated = room.copyWith(
        isFree: !room.isFree,
        nextSlot: !room.isFree ? 'Libre maintenant' : 'Occup?e (mise ? jour admin)',
      );
      await RoomStore.updateRoom(updated);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final filtered = _onlyFree ? _rooms.where((r) => r.isFree).toList() : _rooms;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionTitle(
          title: 'Salles libres',
          subtitle: widget.canManage
              ? 'Gestion admin : mettre à jour la disponibilité'
              : 'Consulte les salles disponibles (mise à jour par l’administration)',
          trailing: FilterChip(
            selected: _onlyFree,
            label: const Text('Libres'),
            onSelected: (v) => setState(() => _onlyFree = v),
          ),
        ),
        if (!widget.canManage)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.blue.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: AppColors.blue, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Seule l’administration peut modifier le statut des salles.',
                    style: TextStyle(color: AppColors.blue, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        if (filtered.isEmpty)
          const SizedBox(
            height: 300,
            child: EmptyState(
              icon: Icons.meeting_room_outlined,
              title: 'Aucune salle libre',
              message: 'Réessaie plus tard ou désactive le filtre.',
            ),
          )
        else
          ...filtered.map(_roomCard),
      ],
    );
  }

  Widget _roomCard(CampusRoom room) {
    final free = room.isFree;
    final color = free ? AppColors.success : AppColors.danger;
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
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.meeting_room, color: color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Salle ${room.name}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        Text('${room.building} • ${room.capacity} places',
                            style: const TextStyle(color: AppColors.muted)),
                      ],
                    ),
                  ),
                  StatusChip(label: free ? 'Libre' : 'Occupée', color: color),
                ],
              ),
              const SizedBox(height: 10),
              Text(room.nextSlot, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: room.features
                    .map((f) => StatusChip(label: f, color: AppColors.blue))
                    .toList(),
              ),
              if (widget.canManage) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _toggle(room),
                  icon: Icon(free ? Icons.lock_outline : Icons.lock_open_outlined),
                  label: Text(free ? 'Marquer occupée' : 'Marquer libre'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
