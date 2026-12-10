import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/settings/data/account_deletion_service.dart';

enum SessionRouteState {
  loading,
  signedOut,
  verifyEmail,
  onboarding,
  ready,
  deletionPending,
}

class SessionGuard extends ChangeNotifier {
  SessionGuard(FirebaseAuth auth, FirebaseFirestore firestore)
    : _auth = auth,
      _firestore = firestore {
    _authSubscription = _auth.authStateChanges().listen(_onAuth);
  }

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _profileSubscription;
  SessionRouteState state = SessionRouteState.loading;
  String? pendingDestination;
  bool clientDeletion = false;

  void _onAuth(User? user) {
    _profileSubscription?.cancel();
    if (user == null) {
      clientDeletion = false;
      state = SessionRouteState.signedOut;
      notifyListeners();
      return;
    }
    state = SessionRouteState.loading;
    notifyListeners();
    SharedPreferences.getInstance().then((preferences) {
      if (_auth.currentUser?.uid == user.uid &&
          preferences.getString(pendingAccountDeletionKey) == user.uid) {
        clientDeletion = true;
        state = SessionRouteState.deletionPending;
        notifyListeners();
      }
    });
    _profileSubscription = _firestore
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .listen(
          (snapshot) {
            final data = snapshot.data();
            FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(
              data?['consents']?['analytics'] == true,
            );
            if (data?['deletionState'] == 'deleting') clientDeletion = true;
            if (data?['deletionState'] == 'pending' || clientDeletion) {
              state = SessionRouteState.deletionPending;
            } else if (user.email != null &&
                !user.emailVerified &&
                user.providerData.every(
                  (provider) => provider.providerId == 'password',
                )) {
              state = SessionRouteState.verifyEmail;
            } else if (data?['onboardingComplete'] == true) {
              state = SessionRouteState.ready;
            } else {
              state = SessionRouteState.onboarding;
            }
            notifyListeners();
          },
          onError: (_) {
            state = SessionRouteState.onboarding;
            notifyListeners();
          },
        );
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _profileSubscription?.cancel();
    super.dispose();
  }
}
