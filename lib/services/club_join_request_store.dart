import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/auth_config.dart';
import '../models/club_join_request.dart';

class ClubJoinRequestStore {
  static const _key = 'mc_club_join_requests_v1';
  static const _col = 'club_join_requests';
  static bool get _official => AuthConfig.firebaseConfigured;
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static Future<List<ClubJoinRequest>> load() async {
    if (_official) {
      try {
        final snap = await _db.collection(_col).get().timeout(const Duration(seconds: 6));
        final list = snap.docs.map((d) => ClubJoinRequest.fromJson(d.data())).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        await _saveLocal(list);
        return list;
      } catch (_) {
        return _loadLocal();
      }
    }
    return _loadLocal();
  }

  static Future<List<ClubJoinRequest>> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>().map(ClubJoinRequest.fromJson).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  static Future<void> _saveLocal(List<ClubJoinRequest> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  static Future<List<ClubJoinRequest>> loadForStudent(String email) async {
    final all = await load();
    final e = email.toLowerCase();
    final list = all.where((r) => r.studentEmail.toLowerCase() == e).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  static Future<List<ClubJoinRequest>> loadForClub(String clubId) async {
    final all = await load();
    final list = all.where((r) => r.clubId == clubId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  static Future<void> add(ClubJoinRequest r) async {
    if (_official) {
      try {
        await _db.collection(_col).doc(r.id).set(r.toJson()).timeout(const Duration(seconds: 6));
      } catch (_) {
        // fallback local
      }
    }
    final items = await _loadLocal();
    items.removeWhere((e) => e.id == r.id);
    items.insert(0, r);
    await _saveLocal(items);
  }

  static Future<void> updateStatus(String id, String status, {String note = ''}) async {
    if (_official) {
      try {
        await _db.collection(_col).doc(id).update({'status': status, 'note': note}).timeout(const Duration(seconds: 6));
      } catch (_) {}
    }
    final items = await _loadLocal();
    final idx = items.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      items[idx] = items[idx].copyWith(status: status, note: note);
      await _saveLocal(items);
    }
  }
}
