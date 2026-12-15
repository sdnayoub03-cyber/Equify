import 'dart:async';
import 'dart:math';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// No Firebase project is required for the rest of Equify to work.
class EquifyPush {
  EquifyPush._();
  static final instance = EquifyPush._();
  bool available = false;
  Future<void> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await Firebase.initializeApp();
      available = true;
    } catch (_) {
      // A development build without google-services.json has no push capability.
    }
  }
  String installationId(SharedPreferences prefs) {
    final existing = prefs.getString('equify_push_installation');
    if (existing != null) return existing;
    final rng = Random.secure();
    final bytes = List.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final id = '${hex.substring(0,8)}-${hex.substring(8,12)}-${hex.substring(12,16)}-${hex.substring(16,20)}-${hex.substring(20)}';
    // Persist before registering so the same ID can be removed at logout.
    return id;
  }
  String preference(String uid) => 'equify_push_enabled_$uid';
  Future<String> register(SharedPreferences prefs, String uid, {bool request = false, String? token}) async {
    if (!available) throw StateError('Firebase non configuré');
    final messaging = FirebaseMessaging.instance;
    final permission = request ? await messaging.requestPermission() : await messaging.getNotificationSettings();
    if (permission.authorizationStatus != AuthorizationStatus.authorized &&
        permission.authorizationStatus != AuthorizationStatus.provisional) {
      throw StateError('Autorise les notifications dans les réglages Android.');
    }
    final id = installationId(prefs);
    await prefs.setString('equify_push_installation', id);
    await messaging.setAutoInitEnabled(true);
    final value = token ?? await messaging.getToken().timeout(const Duration(seconds: 20));
    if (value == null) throw StateError('Téléphone non enregistré');
    final db = Supabase.instance.client;
    if (db.auth.currentUser?.id != uid) throw StateError('Session changée');
    await db.from('equify_push_devices').upsert({
      'user_id': uid, 'installation_id': id, 'token': value,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id,installation_id');
    return value;
  }
  Future<void> unregister(SharedPreferences prefs, String uid) async {
    final id = prefs.getString('equify_push_installation');
    if (id != null && Supabase.instance.client.auth.currentUser?.id == uid) {
      await Supabase.instance.client.from('equify_push_devices').delete().eq('user_id',uid).eq('installation_id',id);
    }
    if (available) {
      await FirebaseMessaging.instance.setAutoInitEnabled(false);
      await FirebaseMessaging.instance.deleteToken();
    }
  }
}
