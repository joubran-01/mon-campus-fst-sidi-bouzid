import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/auth_config.dart';
import '../data/club_data.dart';
import '../models/campus_models.dart';
import 'device_service.dart';

class AppUser {
  final String name;
  final String email;
  final String role; // student | admin | club
  final String groupId;
  final String groupName;
  final String clubId;
  final String clubName;
  final String clubLogoAsset;
  final String deviceId;
  final bool emailVerified;
  final String uid;

  const AppUser({
    required this.name,
    required this.email,
    required this.role,
    this.groupId = '',
    this.groupName = '',
    this.clubId = '',
    this.clubName = '',
    this.clubLogoAsset = '',
    this.deviceId = '',
    this.emailVerified = false,
    this.uid = '',
  });

  bool get isAdmin => role == 'admin';
  bool get isStudent => role == 'student';
  bool get isClub => role == 'club';

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'role': role,
        'groupId': groupId,
        'groupName': groupName,
        'clubId': clubId,
        'clubName': clubName,
        'clubLogoAsset': clubLogoAsset,
        'deviceId': deviceId,
        'emailVerified': emailVerified,
        'uid': uid,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        name: json['name'] as String? ?? '',
        email: json['email'] as String? ?? '',
        role: json['role'] as String? ?? 'student',
        groupId: json['groupId'] as String? ?? '',
        groupName: json['groupName'] as String? ?? '',
        clubId: json['clubId'] as String? ?? '',
        clubName: json['clubName'] as String? ?? '',
        clubLogoAsset: json['clubLogoAsset'] as String? ?? '',
        deviceId: json['deviceId'] as String? ?? '',
        emailVerified: json['emailVerified'] as bool? ?? false,
        uid: json['uid'] as String? ?? '',
      );

  factory AppUser.fromProfile(Map<String, dynamic> p, {required String uid}) => AppUser(
        name: p['name'] as String? ?? '',
        email: p['email'] as String? ?? '',
        role: p['role'] as String? ?? 'student',
        groupId: p['groupId'] as String? ?? '',
        groupName: p['groupName'] as String? ?? '',
        clubId: p['clubId'] as String? ?? '',
        clubName: p['clubName'] as String? ?? '',
        clubLogoAsset: p['clubLogoAsset'] as String? ?? '',
        deviceId: p['deviceId'] as String? ?? '',
        emailVerified: p['emailVerified'] as bool? ?? false,
        uid: uid,
      );
}

class AuthResult {
  final AppUser? user;
  final String? error;
  final bool needsVerification;
  const AuthResult({this.user, this.error, this.needsVerification = false});
}

class RegisterStartResult {
  final bool ok;
  final String? error;
  final String? email;
  final bool emailLinkSent;
  const RegisterStartResult({required this.ok, this.error, this.email, this.emailLinkSent = false});
}

class AuthService {
  static const _sessionKey = 'mc_session_v3';
  static const _usersKey = 'mc_users_v2';
  static const _pendingKey = 'mc_pending_registration_v1';

  static FirebaseAuth get _auth => FirebaseAuth.instance;
  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static bool get _official {
    if (!AuthConfig.firebaseConfigured) return false;
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<void> ensureSeeded() async {
    if (!_official) await _seed();
  }

  static Future<AppUser?> currentUser() async {
    final prefs = await SharedPreferences.getInstance();
    if (_official) {
      final fUser = _auth.currentUser;
      if (fUser == null) {
        // No Firebase session (e.g. demo/local fallback account) - use local session if any.
        final raw = prefs.getString(_sessionKey);
        if (raw == null) return null;
        return AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
      try {
        await fUser.reload();
        final refreshed = _auth.currentUser ?? fUser;
        final doc = await _db.collection('users').doc(refreshed.uid).get();
        if (!doc.exists) {
          final raw = prefs.getString(_sessionKey);
          if (raw == null) return null;
          return AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        }
        final data = doc.data()!;
        // students must be verified
        if ((data['role'] as String? ?? 'student') == 'student') {
          if (!refreshed.emailVerified) {
            // allow known demo student local session
            final raw = prefs.getString(_sessionKey);
            if (raw != null) {
              final u = AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
              if (_demoStudentAccounts.containsKey(u.email.toLowerCase())) return u;
            }
            return null;
          }
          if (data['emailVerified'] != true) {
            await _db.collection('users').doc(refreshed.uid).set({'emailVerified': true}, SetOptions(merge: true));
            data['emailVerified'] = true;
          }
        }
        final user = AppUser.fromProfile(data, uid: refreshed.uid);
        if (AuthConfig.bindToSingleDevice && user.deviceId.isNotEmpty) {
          final thisDevice = await DeviceService.getDeviceId();
          if (user.deviceId != thisDevice) return null;
        }
        await prefs.setString(_sessionKey, jsonEncode(user.toJson()));
        return user;
      } catch (_) {
        final raw = prefs.getString(_sessionKey);
        if (raw == null) return null;
        return AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    }

    final raw = prefs.getString(_sessionKey);
    if (raw == null) return null;
    final session = AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    final users = await _loadUsers();
    final stored = users.cast<Map<String, dynamic>?>().firstWhere(
          (u) => (u?['email'] as String? ?? '').toLowerCase() == session.email.toLowerCase(),
          orElse: () => null,
        );
    if (stored == null) return session;
    final fresh = AppUser.fromJson(stored);
    if (AuthConfig.bindToSingleDevice && fresh.deviceId.isNotEmpty) {
      final thisDevice = await DeviceService.getDeviceId();
      if (fresh.deviceId != thisDevice) return null;
    }
    return fresh;
  }

  static Future<AuthResult> login({
    required String email,
    required String password,
    required String role,
  }) async {
    if (_official) {
      return _loginFirebase(email: email, password: password, role: role);
    }
    return _loginLocal(email: email, password: password, role: role);
  }

  static const _demoStudentAccounts = {
    'sara@fst.tn': {'name': 'Sara (D?mo)', 'password': '123456', 'groupId': '2ing-info', 'groupName': '2?me Ing?nieur Informatique'},
    'etudiant@fst.tn': {'name': '?tudiant D?mo', 'password': '123456', 'groupId': '2ing-info', 'groupName': '2?me Ing?nieur Informatique'},
  };

  static Future<AuthResult> _loginFirebase({
    required String email,
    required String password,
    required String role,
  }) async {
    final normalized = email.trim().toLowerCase();
    try {
      UserCredential cred;
      try {
        cred = await _auth.signInWithEmailAndPassword(email: normalized, password: password);
      } on FirebaseAuthException catch (e) {
        // Auto-provision known demo accounts in Firebase if missing.
        final club = _knownClubByEmail(normalized);
        final isKnownAdmin = normalized == 'admin@fst.tn' && password == 'admin123' && role == 'admin';
        final isKnownClub = club != null && role == 'club' && password == club.password;
        final demoStudent = _demoStudentAccounts[normalized];
        final isKnownStudent = demoStudent != null && role == 'student' && password == (demoStudent['password'] as String);
        final canProvision = isKnownAdmin || isKnownClub || isKnownStudent;
        if (canProvision && (e.code == 'user-not-found' || e.code == 'invalid-credential' || e.code == 'wrong-password' || e.code == 'invalid-login-credentials')) {
          try {
            cred = await _auth.createUserWithEmailAndPassword(email: normalized, password: password);
            final f = cred.user!;
            if (isKnownClub) {
              final c = club;
              await _db.collection('users').doc(f.uid).set({
                'uid': f.uid, 'name': c.name, 'email': normalized, 'role': 'club',
                'groupId': '', 'groupName': '', 'clubId': c.id, 'clubName': c.name,
                'clubLogoAsset': c.logoAsset, 'deviceId': '', 'emailVerified': true,
                'createdAt': FieldValue.serverTimestamp(),
              });
            } else if (isKnownAdmin) {
              await _db.collection('users').doc(f.uid).set({
                'uid': f.uid, 'name': 'Administration FST', 'email': normalized, 'role': 'admin',
                'groupId': '', 'groupName': '', 'clubId': '', 'clubName': '', 'clubLogoAsset': '',
                'deviceId': '', 'emailVerified': true, 'createdAt': FieldValue.serverTimestamp(),
              });
            } else {
              await _db.collection('users').doc(f.uid).set({
                'uid': f.uid, 'name': demoStudent!['name'], 'email': normalized, 'role': 'student',
                'groupId': demoStudent['groupId'], 'groupName': demoStudent['groupName'],
                'clubId': '', 'clubName': '', 'clubLogoAsset': '',
                'deviceId': '', 'emailVerified': true, 'createdAt': FieldValue.serverTimestamp(),
              });
            }
          } on FirebaseAuthException catch (e2) {
            if (e2.code == 'email-already-in-use') {
              // Account exists in Firebase but password differs; allow known demo local fallback.
              final local = await _loginLocal(email: normalized, password: password, role: role);
              if (local.user != null) return local;
              return const AuthResult(error: 'Mot de passe incorrect pour ce compte.');
            }
            return AuthResult(error: _firebaseAuthMessage(e2));
          }
        } else {
          // If it's a known demo account but wrong role selected, give clear message
          if (demoStudent != null && role != 'student') {
            return const AuthResult(error: 'Ce compte est un compte ?tudiant. S?lectionnez "?tudiant".');
          }
          // Fallback: known demo accounts can still work locally if Firebase account/password mismatches.
          final isKnownDemo = isKnownAdmin || isKnownClub || isKnownStudent;
          if (isKnownDemo) {
            final local = await _loginLocal(email: normalized, password: password, role: role);
            if (local.user != null) return local;
          }
          return AuthResult(error: _firebaseAuthMessage(e));
        }
      }

      final fUser = cred.user!;
      await fUser.reload();
      final refreshed = _auth.currentUser ?? fUser;

      final knownClub = _knownClubByEmail(normalized);
      final isKnownAdmin = normalized == 'admin@fst.tn' && role == 'admin';
      final isKnownDemoStudent = _demoStudentAccounts.containsKey(normalized) && role == 'student';
      final isKnownPrivileged = (role == 'club' && knownClub != null) || isKnownAdmin || isKnownDemoStudent;

      final docRef = _db.collection('users').doc(fUser.uid);
      var doc = await docRef.get();
      Map<String, dynamic> data;
      if (!doc.exists) {
        if (role == 'club' && knownClub != null) {
          data = {
            'uid': fUser.uid, 'name': knownClub.name, 'email': normalized, 'role': 'club',
            'groupId': '', 'groupName': '', 'clubId': knownClub.id, 'clubName': knownClub.name,
            'clubLogoAsset': knownClub.logoAsset, 'deviceId': '', 'emailVerified': true,
            'createdAt': FieldValue.serverTimestamp(),
          };
          await docRef.set(data);
        } else if (isKnownAdmin) {
          data = {
            'uid': fUser.uid, 'name': 'Administration FST', 'email': normalized, 'role': 'admin',
            'groupId': '', 'groupName': '', 'clubId': '', 'clubName': '', 'clubLogoAsset': '',
            'deviceId': '', 'emailVerified': true, 'createdAt': FieldValue.serverTimestamp(),
          };
          await docRef.set(data);
        } else if (isKnownDemoStudent) {
          final ds = _demoStudentAccounts[normalized]!;
          data = {
            'uid': fUser.uid, 'name': ds['name'], 'email': normalized, 'role': 'student',
            'groupId': ds['groupId'], 'groupName': ds['groupName'],
            'clubId': '', 'clubName': '', 'clubLogoAsset': '',
            'deviceId': '', 'emailVerified': true, 'createdAt': FieldValue.serverTimestamp(),
          };
          await docRef.set(data);
        } else {
          await _auth.signOut();
          return const AuthResult(error: "Profil Firestore introuvable (collection users). R?inscrivez-vous ou contactez l'administration.");
        }
      } else {
        data = Map<String, dynamic>.from(doc.data()!);
        if (role == 'club' && knownClub != null) {
          final needsFix = (data['role'] as String? ?? '') != 'club' || (data['clubId'] as String? ?? '').isEmpty;
          if (needsFix) {
            data['role'] = 'club';
            data['clubId'] = knownClub.id;
            data['clubName'] = knownClub.name;
            data['clubLogoAsset'] = knownClub.logoAsset;
            data['name'] = ((data['name'] as String?)?.trim().isNotEmpty ?? false) ? data['name'] : knownClub.name;
            data['email'] = normalized;
            await docRef.set(data, SetOptions(merge: true));
          }
        }
        if (isKnownAdmin && (data['role'] as String? ?? '') != 'admin') {
          data['role'] = 'admin';
          data['name'] = ((data['name'] as String?)?.trim().isNotEmpty ?? false) ? data['name'] : 'Administration FST';
          await docRef.set(data, SetOptions(merge: true));
        }
        if (isKnownDemoStudent && (data['role'] as String? ?? '') != 'student') {
          data['role'] = 'student';
          await docRef.set({'role': 'student'}, SetOptions(merge: true));
        }
      }
      final actualRole = (data['role'] as String? ?? '');
      if (actualRole != role) {
        await _auth.signOut();
        return AuthResult(error: 'Type de compte incorrect. Ce compte est "$actualRole" (pas "$role").');
      }

      if (!isKnownPrivileged) {
        if (!refreshed.emailVerified) {
          try { await refreshed.sendEmailVerification(); } catch (_) {}
          await _auth.signOut();
          return const AuthResult(
            needsVerification: true,
            error: "Email non vérifié. Un nouveau lien a été envoyé. Ouvrez le lien puis appuyez sur Se connecter.",
          );
        }
        if (data['emailVerified'] != true) {
          await docRef.set({'emailVerified': true}, SetOptions(merge: true));
          data['emailVerified'] = true;
        }
      } else {
        data['emailVerified'] = true;
        await docRef.set({'emailVerified': true, 'role': role}, SetOptions(merge: true));
      }

      final deviceId = await DeviceService.getDeviceId();
      if (AuthConfig.bindToSingleDevice) {
        final bound = data['deviceId'] as String? ?? '';
        if (bound.isEmpty) {
          await docRef.set({'deviceId': deviceId}, SetOptions(merge: true));
          data['deviceId'] = deviceId;
        } else if (bound != deviceId) {
          await _auth.signOut();
          return const AuthResult(error: "Ce compte est déjà utilisé sur un autre téléphone.");
        }
      } else {
        data['deviceId'] = deviceId;
      }

      final user = AppUser.fromProfile(data, uid: fUser.uid);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_sessionKey, jsonEncode(user.toJson()));
      return AuthResult(user: user);
    } on FirebaseAuthException catch (e) {
      return AuthResult(error: _firebaseAuthMessage(e));
    } catch (e) {
      return AuthResult(error: 'Connexion impossible: $e');
    }
  }

  static String _firebaseAuthMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email ou mot de passe incorrect.';
      case 'invalid-email':
        return 'Email invalide.';
      case 'user-disabled':
        return 'Ce compte est désactivé.';
      case 'network-request-failed':
        return 'Connexion internet indisponible.';
      case 'too-many-requests':
        return 'Trop de tentatives. Réessayez plus tard.';
      case 'operation-not-allowed':
        return "Connexion email/mot de passe non activée dans Firebase Auth.";
      default:
        return "Connexion impossible (${e.code}).";
    }
  }

  // ----------------- Registration (email link) -----------------
  static Future<RegisterStartResult> startRegistration({
    required String name,
    required String email,
    required String password,
    required String role,
    String groupId = '',
    String groupName = '',
  }) async {
    if (_official) {
      return _startRegistrationFirebase(name: name, email: email, password: password, role: role, groupId: groupId, groupName: groupName);
    }
    return _startRegistrationLocal(name: name, email: email, password: password, role: role, groupId: groupId, groupName: groupName);
  }

  static Future<RegisterStartResult> _startRegistrationFirebase({
    required String name,
    required String email,
    required String password,
    required String role,
    String groupId = '',
    String groupName = '',
  }) async {
    final normalized = email.trim().toLowerCase();
    try {
      final cred = await _auth.createUserWithEmailAndPassword(email: normalized, password: password);
      final fUser = cred.user!;
      await fUser.updateDisplayName(name.trim());
      final deviceId = await DeviceService.getDeviceId();
      final profile = {
        'uid': fUser.uid,
        'name': name.trim(),
        'email': normalized,
        'role': role,
        'groupId': groupId,
        'groupName': groupName,
        'clubId': '',
        'clubName': '',
        'clubLogoAsset': '',
        'deviceId': AuthConfig.bindToSingleDevice ? deviceId : '',
        'emailVerified': false,
        'createdAt': FieldValue.serverTimestamp(),
      };
      await _db.collection('users').doc(fUser.uid).set(profile);
      await fUser.sendEmailVerification();
      await _auth.signOut();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_pendingKey, jsonEncode({'email': normalized, 'password': password, 'name': name.trim(), 'role': role, 'remote': true}));
      return RegisterStartResult(ok: true, email: normalized, emailLinkSent: true);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        return const RegisterStartResult(ok: false, error: 'Un compte existe déjà avec cet email.');
      }
      return RegisterStartResult(ok: false, error: _firebaseAuthMessage(e));
    } catch (e) {
      return RegisterStartResult(ok: false, error: 'Inscription impossible: $e');
    }
  }

  static Future<RegisterStartResult> resendVerificationEmailForCurrent() async {
    if (!_official) return const RegisterStartResult(ok: false, error: 'Mode démo.');
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pendingKey);
    if (raw == null) return const RegisterStartResult(ok: false, error: "Aucune inscription en attente.");
    final p = jsonDecode(raw) as Map<String, dynamic>;
    final email = p['email'] as String? ?? '';
    final password = p['password'] as String? ?? '';
    try {
      final cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
      await cred.user?.sendEmailVerification();
      await _auth.signOut();
      return RegisterStartResult(ok: true, email: email, emailLinkSent: true);
    } catch (e) {
      return RegisterStartResult(ok: false, error: "Impossible d'envoyer le lien: $e");
    }
  }

  static Future<AuthResult> confirmRegistration(String codeInput) async {
    // For Firebase link flow we don't use code. We check if user verified.
    if (_official) {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_pendingKey);
      if (raw == null) return const AuthResult(error: "Aucune inscription en attente.");
      final p = jsonDecode(raw) as Map<String, dynamic>;
      final email = p['email'] as String? ?? '';
      final password = p['password'] as String? ?? '';
      try {
        final cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
        await cred.user?.reload();
        final f = _auth.currentUser ?? cred.user!;
        if (!f.emailVerified) {
          await _auth.signOut();
          return const AuthResult(needsVerification: true, error: "Email pas encore vérifié. Ouvrez le lien reçu par email puis réessayez.");
        }
        await _db.collection('users').doc(f.uid).set({'emailVerified': true}, SetOptions(merge: true));
        final doc = await _db.collection('users').doc(f.uid).get();
        final user = AppUser.fromProfile(doc.data() ?? {}, uid: f.uid);
        await prefs.remove(_pendingKey);
        await prefs.setString(_sessionKey, jsonEncode(user.toJson()));
        return AuthResult(user: user);
      } on FirebaseAuthException catch (e) {
        return AuthResult(error: _firebaseAuthMessage(e));
      } catch (e) {
        return AuthResult(error: 'Vérification impossible: $e');
      }
    }
    return _confirmRegistrationLocal(codeInput);
  }

  static Future<void> cancelPendingRegistration() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingKey);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    if (_official) {
      try { await _auth.signOut(); } catch (_) {}
    }
  }

  static Club? _knownClubByEmail(String email) {
    for (final c in ClubData.clubs) {
      if (c.email.toLowerCase() == email.toLowerCase()) return c;
    }
    return null;
  }

  // ----------------- local demo store -----------------
  static Future<void> _seed() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.containsKey(_usersKey)) return;
    final users = <Map<String, dynamic>>[
      {'name': 'Administration FST', 'email': 'admin@fst.tn', 'password': 'admin123', 'role': 'admin', 'groupId': '', 'groupName': '', 'clubId': '', 'clubName': '', 'clubLogoAsset': '', 'deviceId': '', 'emailVerified': true},
      {'name': 'Sara (D?mo)', 'email': 'sara@fst.tn', 'password': '123456', 'role': 'student', 'groupId': '2ing-info', 'groupName': '2?me Ing?nieur Informatique', 'clubId': '', 'clubName': '', 'clubLogoAsset': '', 'deviceId': '', 'emailVerified': true},
      {'name': '?tudiant D?mo', 'email': 'etudiant@fst.tn', 'password': '123456', 'role': 'student', 'groupId': '2ing-info', 'groupName': '2?me Ing?nieur Informatique', 'clubId': '', 'clubName': '', 'clubLogoAsset': '', 'deviceId': '', 'emailVerified': true},
      ...ClubData.clubs.map((c) => {'name': c.name, 'email': c.email, 'password': c.password, 'role': 'club', 'groupId': '', 'groupName': '', 'clubId': c.id, 'clubName': c.name, 'clubLogoAsset': c.logoAsset, 'deviceId': '', 'emailVerified': true}),
    ];
    await prefs.setString(_usersKey, jsonEncode(users));
  }

  static List<Map<String, dynamic>> _defaultUsers() => <Map<String, dynamic>>[
        {'name': 'Administration FST', 'email': 'admin@fst.tn', 'password': 'admin123', 'role': 'admin', 'groupId': '', 'groupName': '', 'clubId': '', 'clubName': '', 'clubLogoAsset': '', 'deviceId': '', 'emailVerified': true},
        {'name': 'Sara (D?mo)', 'email': 'sara@fst.tn', 'password': '123456', 'role': 'student', 'groupId': '2ing-info', 'groupName': '2?me Ing?nieur Informatique', 'clubId': '', 'clubName': '', 'clubLogoAsset': '', 'deviceId': '', 'emailVerified': true},
        {'name': '?tudiant D?mo', 'email': 'etudiant@fst.tn', 'password': '123456', 'role': 'student', 'groupId': '2ing-info', 'groupName': '2?me Ing?nieur Informatique', 'clubId': '', 'clubName': '', 'clubLogoAsset': '', 'deviceId': '', 'emailVerified': true},
        ...ClubData.clubs.map((c) => {'name': c.name, 'email': c.email, 'password': c.password, 'role': 'club', 'groupId': '', 'groupName': '', 'clubId': c.id, 'clubName': c.name, 'clubLogoAsset': c.logoAsset, 'deviceId': '', 'emailVerified': true}),
      ];

  static Future<List<Map<String, dynamic>>> _loadUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_usersKey);
    List<Map<String, dynamic>> users;
    if (raw == null) {
      users = _defaultUsers();
      await prefs.setString(_usersKey, jsonEncode(users));
      return users;
    }
    users = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    // Ensure demo accounts exist even if local store was created before.
    final defaults = _defaultUsers();
    var changed = false;
    for (final d in defaults) {
      final email = (d['email'] as String).toLowerCase();
      final exists = users.any((u) => (u['email'] as String? ?? '').toLowerCase() == email);
      if (!exists) { users.add(d); changed = true; }
    }
    if (changed) await prefs.setString(_usersKey, jsonEncode(users));
    return users;
  }

  static Future<void> _saveUsers(List<Map<String, dynamic>> users) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_usersKey, jsonEncode(users));
  }

  static Future<AuthResult> _loginLocal({required String email, required String password, required String role}) async {
    final users = await _loadUsers();
    final normalized = email.trim().toLowerCase();
    final match = users.cast<Map<String, dynamic>?>().firstWhere(
          (u) => (u?['email'] as String? ?? '').toLowerCase() == normalized && u?['password'] == password && u?['role'] == role,
          orElse: () => null,
        );
    if (match == null) {
      return AuthResult(error: role == 'club' ? 'Nom du club ou mot de passe incorrect.' : 'Email, mot de passe ou type de compte incorrect.');
    }
    if (match['emailVerified'] != true) {
      return const AuthResult(needsVerification: true, error: "Email non vérifié. Terminez la vérification.");
    }
    final deviceId = await DeviceService.getDeviceId();
    if (AuthConfig.bindToSingleDevice) {
      final bound = match['deviceId'] as String? ?? '';
      if (bound.isEmpty) {
        match['deviceId'] = deviceId;
        await _saveUsers(users);
      } else if (bound != deviceId) {
        return const AuthResult(error: "Ce compte est déjà utilisé sur un autre téléphone.");
      }
    }
    final user = AppUser.fromJson(match);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(user.toJson()));
    return AuthResult(user: user);
  }

  static Future<RegisterStartResult> _startRegistrationLocal({required String name, required String email, required String password, required String role, String groupId = '', groupName = ''}) async {
    final normalized = email.trim().toLowerCase();
    final users = await _loadUsers();
    final exists = users.any((u) => (u['email'] as String? ?? '').toLowerCase() == normalized);
    if (exists) return const RegisterStartResult(ok: false, error: 'Un compte existe déjà avec cet email.');
    final code = (100000 + Random().nextInt(900000)).toString();
    final pending = {
      'name': name.trim(), 'email': normalized, 'password': password, 'role': role,
      'groupId': groupId, 'groupName': groupName, 'code': code,
      'expiresAt': DateTime.now().add(const Duration(minutes: 10)).toIso8601String(),
      'createdAt': DateTime.now().toIso8601String(), 'remote': false,
    };
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingKey, jsonEncode(pending));
    // In demo mode we "send" by returning ok; UI shows message.
    return RegisterStartResult(ok: true, email: normalized, emailLinkSent: false);
  }

  static Future<AuthResult> _confirmRegistrationLocal(String codeInput) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pendingKey);
    if (raw == null) return const AuthResult(error: "Aucune inscription en attente.");
    final p = jsonDecode(raw) as Map<String, dynamic>;
    final code = (p['code'] as String? ?? '').trim();
    final expires = DateTime.tryParse(p['expiresAt'] as String? ?? '');
    if (expires != null && DateTime.now().isAfter(expires)) {
      return const AuthResult(error: 'Code expiré. Renvoyez un nouveau code.');
    }
    if (codeInput.trim() != code) return const AuthResult(error: 'Code incorrect.');
    final users = await _loadUsers();
    final email = p['email'] as String? ?? '';
    final exists = users.any((u) => (u['email'] as String? ?? '').toLowerCase() == email.toLowerCase());
    if (exists) {
      await prefs.remove(_pendingKey);
      return const AuthResult(error: 'Un compte existe déjà avec cet email.');
    }
    final deviceId = await DeviceService.getDeviceId();
    final userMap = {
      'name': p['name'], 'email': email, 'password': p['password'], 'role': p['role'],
      'groupId': p['groupId'] ?? '', 'groupName': p['groupName'] ?? '',
      'clubId': '', 'clubName': '', 'clubLogoAsset': '',
      'deviceId': AuthConfig.bindToSingleDevice ? deviceId : '',
      'emailVerified': true,
    };
    users.add(userMap);
    await _saveUsers(users);
    await prefs.remove(_pendingKey);
    final user = AppUser.fromJson(userMap);
    await prefs.setString(_sessionKey, jsonEncode(user.toJson()));
    return AuthResult(user: user);
  }
}
