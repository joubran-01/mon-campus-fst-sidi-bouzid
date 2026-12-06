import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/auth_config.dart';
import '../models/announcement.dart';

class AnnouncementStore {
  static const _key = 'mc_announcements_v2';
  static const _col = 'announcements';
  static bool get _official => AuthConfig.firebaseConfigured;
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static List<CampusAnnouncement> _seed() {
    final now = DateTime.now();
    return [
      CampusAnnouncement(id: 'a1', title: 'Examen JEE d?plac? en salle B3', body: 'L?examen JEE de demain est d?plac? en salle B3. Merci d?arriver 15 minutes avant le d?but.', category: 'Examens', date: now.subtract(const Duration(minutes: 20)), isImportant: true, authorName: 'Administration FST', authorRole: 'admin'),
      CampusAnnouncement(id: 'a2', title: 'Atelier Flutter - Club Dev', body: 'Un atelier Flutter aura lieu mercredi ? 16h au Lab 1. Inscription gratuite pour les ?tudiants FST.', category: 'Clubs', date: now.subtract(const Duration(hours: 3)), authorName: 'Administration FST', authorRole: 'admin'),
      CampusAnnouncement(id: 'a3', title: 'Maintenance r?seau', body: 'Une maintenance r?seau est pr?vue jeudi de 12h ? 14h. Le Wi-Fi peut ?tre interrompu.', category: 'Administration', date: now.subtract(const Duration(days: 1, hours: 2)), authorName: 'Administration FST', authorRole: 'admin'),
      CampusAnnouncement(id: 'a4', title: 'Biblioth?que ouverte samedi', body: 'La biblioth?que sera ouverte samedi de 9h ? 13h pour la p?riode de r?vision.', category: 'Campus', date: now.subtract(const Duration(days: 2)), authorName: 'Administration FST', authorRole: 'admin'),
    ];
  }

  static Future<List<CampusAnnouncement>> load() async {
    if (_official) {
      try {
        return await _loadRemote().timeout(const Duration(seconds: 6));
      } catch (_) {
        return _loadLocal();
      }
    }
    return _loadLocal();
  }

  static Future<List<CampusAnnouncement>> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      final seeded = _seed();
      await save(seeded);
      return seeded;
    }
    final list = (jsonDecode(raw) as List)
        .cast<Map<String, dynamic>>()
        .map(CampusAnnouncement.fromJson)
        .toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  static Future<List<CampusAnnouncement>> _loadRemote() async {
    final snap = await _db.collection(_col).orderBy('date', descending: true).get().timeout(const Duration(seconds: 6));
    if (snap.docs.isEmpty) {
      final seeded = _seed();
      for (final a in seeded) {
        await _db.collection(_col).doc(a.id).set(a.toJson()).timeout(const Duration(seconds: 6));
      }
      await save(seeded);
      return seeded;
    }
    final list = snap.docs.map((d) => CampusAnnouncement.fromJson(d.data())).toList();
    await save(list); // cache locally
    return list;
  }

  static Future<void> save(List<CampusAnnouncement> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  static Future<List<CampusAnnouncement>> add(CampusAnnouncement item) async {
    final items = await _loadLocal();
    items.removeWhere((e) => e.id == item.id);
    items.insert(0, item);
    await save(items);
    if (_official) {
      try { await _db.collection(_col).doc(item.id).set(item.toJson()).timeout(const Duration(seconds: 6)); } catch (_) {}
    }
    return items;
  }

  static Future<List<CampusAnnouncement>> update(CampusAnnouncement item) async {
    final items = await _loadLocal();
    final idx = items.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      items[idx] = item;
    } else {
      items.insert(0, item);
    }
    await save(items);
    if (_official) {
      try { await _db.collection(_col).doc(item.id).set(item.toJson(), SetOptions(merge: true)).timeout(const Duration(seconds: 6)); } catch (_) {}
    }
    return items;
  }

  static Future<List<CampusAnnouncement>> delete(String id) async {
    final items = await _loadLocal();
    items.removeWhere((e) => e.id == id);
    await save(items);
    if (_official) {
      try { await _db.collection(_col).doc(id).delete().timeout(const Duration(seconds: 6)); } catch (_) {}
    }
    return items;
  }
}
