import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/auth_config.dart';
import '../data/schedule_data.dart';
import '../models/campus_models.dart';

class RoomStore {
  static const _key = 'mc_rooms_v4';
  static const _col = 'rooms';
  static bool get _official => AuthConfig.firebaseConfigured;
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static String _buildingFor(String name) {
    final n = name.toLowerCase();
    if (n.contains('amphi')) return 'Amphis';
    if (n.startsWith('tp') || n.contains('info')) return 'Bloc Informatique / TP';
    if (n.contains('labo') || n.startsWith('lp') || n.contains('lab')) return 'Laboratoires';
    if (n.startsWith('td')) return 'Bloc TD';
    if (n.startsWith('salle')) return 'Salles';
    return 'Campus FST';
  }

  static int _capacityFor(String name) {
    final n = name.toLowerCase();
    if (n.contains('amphi')) return 200;
    if (n.startsWith('tp') || n.contains('info')) return 30;
    if (n.contains('labo') || n.startsWith('lp')) return 24;
    if (n.startsWith('td')) return 35;
    return 40;
  }

  static List<String> _featuresFor(String name) {
    final n = name.toLowerCase();
    if (n.contains('amphi')) return const ['Amphi', 'Projecteur'];
    if (n.startsWith('tp') || n.contains('info')) return const ['PC', 'Projecteur'];
    if (n.contains('labo') || n.startsWith('lp')) return const ['Labo', 'Mat?riel'];
    return const ['Tableau'];
  }

  static List<CampusRoom> _seed() {
    final names = <String>{};
    for (final g in ScheduleData.groups) {
      for (final c in g.courses) {
        final r = c.room.trim();
        if (r.isEmpty) continue;
        final low = r.toLowerCase();
        if (low == 'l1' || low == 'b2') continue; // non utilis?s ? la FST
        names.add(r);
      }
    }
    final sorted = names.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return [
      for (var i = 0; i < sorted.length; i++)
        CampusRoom(
          id: 'room_${i + 1}',
          name: sorted[i],
          building: _buildingFor(sorted[i]),
          capacity: _capacityFor(sorted[i]),
          isFree: i.isEven,
          nextSlot: i.isEven ? 'Libre (voir emploi du temps)' : 'Occup?e (voir emploi du temps)',
          features: _featuresFor(sorted[i]),
        ),
    ];
  }

  static Future<List<CampusRoom>> load() async {
    if (_official) {
      try {
        return await _loadRemote().timeout(const Duration(seconds: 8));
      } catch (_) {
        return _loadLocal();
      }
    }
    return _loadLocal();
  }

  static Future<List<CampusRoom>> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      final seeded = _seed();
      await save(seeded);
      return seeded;
    }
    final list = (jsonDecode(raw) as List)
        .cast<Map<String, dynamic>>()
        .map(CampusRoom.fromJson)
        .toList();
    final hasBad = list.any((r) => r.name.toLowerCase() == 'l1' || r.name.toLowerCase() == 'b2');
    if (hasBad || list.isEmpty) {
      final seeded = _seed();
      await save(seeded);
      return seeded;
    }
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  static Future<List<CampusRoom>> _loadRemote() async {
    final snap = await _db.collection(_col).get().timeout(const Duration(seconds: 6));
    if (snap.docs.isEmpty) {
      final seeded = _seed();
      for (final r in seeded) {
        await _db.collection(_col).doc(r.id).set(r.toJson()).timeout(const Duration(seconds: 6));
      }
      await save(seeded);
      return seeded;
    }
    var list = snap.docs.map((d) => CampusRoom.fromJson(d.data())).toList();
    final hasBad = list.any((r) => r.name.toLowerCase() == 'l1' || r.name.toLowerCase() == 'b2');
    if (hasBad) {
      final seeded = _seed();
      for (final r in seeded) {
        await _db.collection(_col).doc(r.id).set(r.toJson()).timeout(const Duration(seconds: 6));
      }
      for (final d in snap.docs) {
        final name = (d.data()['name'] as String? ?? '').toLowerCase();
        if (name == 'l1' || name == 'b2') {
          await _db.collection(_col).doc(d.id).delete().timeout(const Duration(seconds: 6));
        }
      }
      list = seeded;
    }
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    await save(list);
    return list;
  }

  static Future<void> save(List<CampusRoom> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  static Future<List<CampusRoom>> updateRoom(CampusRoom room) async {
    final items = await _loadLocal();
    final idx = items.indexWhere((e) => e.id == room.id);
    if (idx >= 0) items[idx] = room;
    items.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    await save(items);
    if (_official) {
      try { await _db.collection(_col).doc(room.id).set(room.toJson(), SetOptions(merge: true)).timeout(const Duration(seconds: 6)); } catch (_) {}
    }
    return items;
  }
}
