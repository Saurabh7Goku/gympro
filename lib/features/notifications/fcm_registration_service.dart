import 'package:cloud_firestore/cloud_firestore.dart';

import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class FcmRegistrationService {
  FcmRegistrationService(this._firestore, this._messaging);
  final FirebaseFirestore _firestore;
  final FirebaseMessaging _messaging;
  static const _uuid = Uuid();
  static StreamSubscription<String>? _tokenSubscription;
  static String? _subscriptionUid;

  Future<bool> requestAndRegister(String uid) async {
    if (kIsWeb) return false;
    final permission = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (permission.authorizationStatus != AuthorizationStatus.authorized &&
        permission.authorizationStatus != AuthorizationStatus.provisional)
      return false;
    final token = await _messaging.getToken();
    if (token == null || token.isEmpty) return false;
    await _store(uid, token);
    if (_subscriptionUid != uid) {
      await _tokenSubscription?.cancel();
      _subscriptionUid = uid;
      _tokenSubscription = _messaging.onTokenRefresh.listen((newToken) {
        _store(uid, newToken).catchError((Object _) {});
      });
    }
    return true;
  }

  Future<void> unregister(String uid) async {
    await _tokenSubscription?.cancel();
    _tokenSubscription = null;
    _subscriptionUid = null;
    final preferences = await SharedPreferences.getInstance();
    final installationId = preferences.getString('fitforge_installation_id');
    if (installationId != null)
      await _firestore
          .collection('users')
          .doc(uid)
          .collection('devices')
          .doc(installationId)
          .delete();
  }

  Future<void> _store(String uid, String token) async {
    final preferences = await SharedPreferences.getInstance();
    var installationId = preferences.getString('fitforge_installation_id');
    if (installationId == null) {
      installationId = _uuid.v4();
      await preferences.setString('fitforge_installation_id', installationId);
    }
    final ref = _firestore
        .collection('users')
        .doc(uid)
        .collection('devices')
        .doc(installationId);
    final existing = await ref.get();
    final now = DateTime.now().toUtc();
    await ref.set({
      'schemaVersion': 1,
      'createdAt':
          existing.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'clientUpdatedAt': Timestamp.fromDate(now),
      'revision': (existing.data()?['revision'] as int? ?? -1) + 1,
      'payload': {
        'fcmToken': token,
        'platform': kIsWeb
            ? 'web'
            : defaultTargetPlatform == TargetPlatform.iOS
            ? 'ios'
            : defaultTargetPlatform == TargetPlatform.android
            ? 'android'
            : 'other',
        'updatedAtUtc': now.toIso8601String(),
      },
    }, SetOptions(merge: true));
  }
}
