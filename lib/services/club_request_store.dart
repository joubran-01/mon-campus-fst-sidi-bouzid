import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/auth_config.dart';
import '../models/campus_models.dart';

class ClubRequestStore {
  static const _key = 'mc_club_requests_v1';
  static const _col = 'club_requests';
  static bool get _official => AuthConfig.firebaseConfigured;
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static Future<List<ClubRequest>> load() async {
    if (_official) {
      try {
        return await _loadRemote().timeout(const Duration(seconds: 6));
      } catch (_) {
        return _loadLocal();
      }
    }
    return _loadLocal();
  }

  static Future<List<ClubRequest>> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    final list = (jsonDecode(raw) as List)
        .cast<Map<String, dynamic>>()
        .map(ClubRequest.fromJson)
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  static Future<List<ClubRequest>> _loadRemote() async {
    final snap = await _db.collection(_col).orderBy('createdAt', descending: true).get().timeout(const Duration(seconds: 6));
    final list = snap.docs.map((d) => ClubRequest.fromJson(d.data())).toList();
    await save(list);
    return list;
  }

  static Future<void> save(List<ClubRequest> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  static Future<List<ClubRequest>> add(ClubRequest item) async {
    final items = await _loadLocal();
    items.insert(0, item);
    await save(items);
    if (_official) {
      try { await _db.collection(_col).doc(item.id).set(item.toJson()).timeout(const Duration(seconds: 6)); } catch (_) {}
    }
    return items;
  }

  static Future<List<ClubRequest>> updateStatus(String id, String status, String adminNote) async {
    final items = await _loadLocal();
    final idx = items.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      items[idx] = items[idx].copyWith(status: status, adminNote: adminNote);
      await save(items);
    }
    if (_official) {
      try { await _db.collection(_col).doc(id).set({'status': status, 'adminNote': adminNote}, SetOptions(merge: true)).timeout(const Duration(seconds: 6)); } catch (_) {}
    }
    return items;
  }
}
