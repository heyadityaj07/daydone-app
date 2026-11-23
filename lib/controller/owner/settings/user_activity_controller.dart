import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class UserActivityController extends GetxController
    with WidgetsBindingObserver {
  Timer? _activityTimer;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _startActivityTracking();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startActivityTracking();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _stopActivityTracking();
    }
  }

  void _startActivityTracking() {
    _stopActivityTracking(); // Ensure no duplicate timers
    _updateActivityTimestamp();
    _activityTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      _updateActivityTimestamp();
    });
  }

  void _stopActivityTracking() {
    _activityTimer?.cancel();
    _activityTimer = null;
  }

  Future<void> _updateActivityTimestamp() async {
    final uid = _auth.currentUser?.uid;
    final tenantId = AppPreferences.getTenantId();
    final role = AppPreferences.getRole()?.toLowerCase() ?? '';

    if (uid == null || tenantId == null) return;

    try {
      final updates = <String, dynamic>{
        'app_lastActiveAt': FieldValue.serverTimestamp(),
      };

      if (Platform.isAndroid) {
        updates['app_androidLastActiveAt'] = FieldValue.serverTimestamp();
      } else if (Platform.isIOS) {
        updates['app_iosLastActiveAt'] = FieldValue.serverTimestamp();
      }

      // Always update the user's own last-active timestamp (everyone has permission)
      await _db.collection('users').doc(uid).update(updates);

      // Only owners have write permission to the tenants document
      if (role != 'employee') {
        await _db.collection('tenants').doc(tenantId).update({
          'app_updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('UserActivityController: Failed to update activity: $e');
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopActivityTracking();
    super.onClose();
  }
}
