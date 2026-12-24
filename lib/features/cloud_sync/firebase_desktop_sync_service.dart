import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Shared Firebase Cloud Sync engine matching Glint Desktop (`desktop-93918`).
/// Reads and writes the EXACT same Firestore vault document at:
///   `/users/{uid}/glint/vault`
/// so recents, signatures, stamps, annotations, forms, PDF Spaces, and settings
/// stay synchronized seamlessly between Glint Mobile and Glint Desktop.
class FirebaseDesktopSyncService extends ChangeNotifier {
  static const String projectId = 'desktop-93918';
  static const String apiKey = 'AIzaSyAsGbmUHclmtQB9GB9adbV6C66LRNPrTfU';
  static const String authDomain = 'desktop-93918.firebaseapp.com';
  static const String storageBucket = 'desktop-93918.firebasestorage.app';

  static const String _prefKeySession = 'glint_fb_session_v1';
  static const String _prefKeyVault = 'glint_local_vault_v1';

  bool connected = false;
  bool busy = false;
  String uid = '';
  String email = '';
  String displayName = '';
  String? photoUrl;
  String idToken = '';
  String refreshToken = '';
  DateTime? lastSyncAt;
  String statusMessage = 'Offline / Local Vault Mode';
  Map<String, dynamic> vault = <String, dynamic>{};

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final rawVault = prefs.getString(_prefKeyVault);
    if (rawVault != null) {
      try {
        vault = jsonDecode(rawVault) as Map<String, dynamic>;
      } catch (_) {}
    }
    final rawSession = prefs.getString(_prefKeySession);
    if (rawSession != null) {
      try {
        final map = jsonDecode(rawSession) as Map<String, dynamic>;
        uid = (map['uid'] ?? '').toString();
        email = (map['email'] ?? '').toString();
        displayName = (map['displayName'] ?? 'Glint User').toString();
        photoUrl = map['photoUrl']?.toString();
        idToken = (map['idToken'] ?? '').toString();
        refreshToken = (map['refreshToken'] ?? '').toString();
        connected = uid.isNotEmpty && idToken.isNotEmpty;
        if (connected) {
          statusMessage = 'Synced with Glint Desktop ($email)';
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  /// One-click Google Sign-In exchanged with Firebase Auth (`desktop-93918`).
  Future<void> signInWithGoogle() async {
    busy = true;
    statusMessage = 'Opening Google Sign-In…';
    notifyListeners();

    try {
      await GoogleSignIn.instance.initialize();
      final GoogleSignInAccount account =
          await GoogleSignIn.instance.authenticate();
      final GoogleSignInAuthentication auth = account.authentication;
      final String? googleIdToken = auth.idToken;
      if (googleIdToken == null || googleIdToken.isEmpty) {
        throw Exception('No Google ID token returned.');
      }

      final uri = Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:signInWithIdp?key=$apiKey',
      );
      final res = await http.post(
        uri,
        headers: <String, String>{'Content-Type': 'application/json'},
        body: jsonEncode(<String, dynamic>{
          'postBody': 'id_token=$googleIdToken&providerId=google.com',
          'requestUri': 'https://$authDomain',
          'returnIdpCredential': true,
          'returnSecureToken': true,
        }),
      );
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw Exception('Firebase auth failed (${res.statusCode}): ${res.body}');
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      idToken = (body['idToken'] ?? '').toString();
      refreshToken = (body['refreshToken'] ?? '').toString();
      uid = (body['localId'] ?? '').toString();
      email = (body['email'] ?? account.email).toString();
      displayName =
          (body['displayName'] ?? account.displayName ?? 'Glint User').toString();
      photoUrl = body['photoUrl']?.toString() ?? account.photoUrl;
      connected = true;
      statusMessage = 'Connected as $email';

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefKeySession,
        jsonEncode(<String, dynamic>{
          'uid': uid,
          'email': email,
          'displayName': displayName,
          'photoUrl': photoUrl,
          'idToken': idToken,
          'refreshToken': refreshToken,
        }),
      );

      await pullVault();
    } catch (e) {
      statusMessage = 'Sign-in error: $e';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    connected = false;
    uid = '';
    email = '';
    displayName = '';
    photoUrl = null;
    idToken = '';
    refreshToken = '';
    statusMessage = 'Offline / Local Vault Mode';
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKeySession);
    notifyListeners();
  }

  Future<void> _refreshIdTokenIfNeeded() async {
    if (refreshToken.isEmpty) return;
    final uri =
        Uri.parse('https://securetoken.googleapis.com/v1/token?key=$apiKey');
    final res = await http.post(
      uri,
      body: <String, String>{
        'grant_type': 'refresh_token',
        'refresh_token': refreshToken,
      },
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      idToken = (body['id_token'] ?? idToken).toString();
      refreshToken = (body['refresh_token'] ?? refreshToken).toString();
    }
  }

  /// Pulls the exact JSON vault saved by Glint Desktop from Firestore.
  Future<void> pullVault() async {
    if (!connected) return;
    busy = true;
    notifyListeners();
    try {
      await _refreshIdTokenIfNeeded();
      final uri = Uri.parse(
        'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents/users/$uid/glint/vault',
      );
      final res = await http.get(
        uri,
        headers: <String, String>{'Authorization': 'Bearer $idToken'},
      );
      if (res.statusCode == 200) {
        final doc = jsonDecode(res.body) as Map<String, dynamic>;
        final payloadRaw =
            doc['fields']?['payloadJson']?['stringValue']?.toString();
        if (payloadRaw != null && payloadRaw.isNotEmpty) {
          vault = jsonDecode(payloadRaw) as Map<String, dynamic>;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_prefKeyVault, jsonEncode(vault));
          lastSyncAt = DateTime.now();
          statusMessage = 'Synced from Desktop vault';
        }
      } else if (res.statusCode == 404) {
        statusMessage = 'No Desktop backup yet — tap Backup Vault';
      } else {
        statusMessage = 'Sync pull failed (${res.statusCode})';
      }
    } catch (e) {
      statusMessage = 'Pull error: $e';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Pushes the mobile vault back to Firestore so Glint Desktop sees updates.
  Future<void> pushVault() async {
    if (!connected) return;
    busy = true;
    notifyListeners();
    try {
      await _refreshIdTokenIfNeeded();
      final uri = Uri.parse(
        'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents/users/$uid/glint/vault',
      );
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final payloadJson = jsonEncode(vault.isEmpty ? <String, dynamic>{'updatedFrom': 'mobile'} : vault);
      final body = jsonEncode(<String, dynamic>{
        'fields': <String, dynamic>{
          'payloadJson': <String, String>{'stringValue': payloadJson},
          'updatedAt': <String, String>{'stringValue': nowIso},
          'email': <String, String>{'stringValue': email},
          'appVersion': <String, String>{'stringValue': '4.1.0-mobile'},
        },
      });
      final res = await http.patch(
        uri,
        headers: <String, String>{
          'Authorization': 'Bearer $idToken',
          'Content-Type': 'application/json',
        },
        body: body,
      );
      if (res.statusCode >= 200 && res.statusCode < 300) {
        lastSyncAt = DateTime.now();
        statusMessage = 'Vault synced with Glint Desktop';
      } else {
        statusMessage = 'Sync push failed (${res.statusCode})';
      }
    } catch (e) {
      statusMessage = 'Push error: $e';
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
