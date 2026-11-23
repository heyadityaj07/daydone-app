import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/services/fcm_service.dart';
import 'package:day_done/routes/routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class EmployeeProfileController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── State ──────────────────────────────────────────────────────────────────
  var fullName = "".obs;
  var email = "".obs;
  var phoneNumber = "".obs;
  var status = "Active".obs;
  var companyName = "".obs;
  var jobsAssigned = 0.obs;
  var customerAccess = false.obs;
  var isLoading = false.obs;
  var isBiometricsEnabled = false.obs;

  // Track the current theme mode reactively to ensure UI rebuilds
  var currentThemeMode = ThemeMode.system.obs;

  void updateThemeMode(ThemeMode mode) {
    currentThemeMode.value = mode;
    update(); // Force a rebuild
  }

  // ─── Text Controllers ────────────────────────────────────────────────────────
  late TextEditingController nameTextController;
  late TextEditingController emailTextController;
  late TextEditingController phoneTextController;

  StreamSubscription? _userSub;
  StreamSubscription? _tenantSub;
  StreamSubscription? _jobsSub;

  @override
  void onInit() {
    super.onInit();
    nameTextController = TextEditingController();
    emailTextController = TextEditingController();
    phoneTextController = TextEditingController();
    _loadInitialData();
    isBiometricsEnabled.value = AppPreferences.isBiometricsEnabled();
    _startListeners();
  }

  Future<void> toggleBiometrics(bool value) async {
    isBiometricsEnabled.value = value;
    await AppPreferences.setBiometricsEnabled(value);
  }

  @override
  void onClose() {
    _userSub?.cancel();
    _tenantSub?.cancel();
    _jobsSub?.cancel();
    nameTextController.dispose();
    emailTextController.dispose();
    phoneTextController.dispose();
    super.onClose();
  }

  void _loadInitialData() {
    fullName.value = AppPreferences.getDisplayName() ?? "User";
    email.value = AppPreferences.getEmail() ?? "";

    nameTextController.text = fullName.value;
    emailTextController.text = email.value;
  }

  Future<void> updateProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    isLoading.value = true;
    try {
      await _db.collection('users').doc(uid).update({
        'fullName': nameTextController.text.trim(),
        'phoneNumber': phoneTextController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Get.back();
      AppSnackbar().show(
        title: 'Success',
        message: 'Profile updated',
        position: SnackPosition.BOTTOM,
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update profile: $e',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    // Clear local session immediately so AuthGate/Splash doesn't bounce back
    await AppPreferences.clearUserSession();
    
    // Clear FCM token and sign out in background to avoid delay
    FCMService.instance.clearTokenOnLogout();
    await FirebaseAuth.instance.signOut();

    Get.offAllNamed(Routes.authGate);
    AppSnackbar().show(
      title: 'Logout',
      message: 'Logged out successfully',
      position: SnackPosition.BOTTOM,
      type: SnackType.success,
    );
  }

  void _startListeners() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Listen to User document
    _userSub = _db.collection('users').doc(user.uid).snapshots().listen((snap) {
      if (snap.exists) {
        final data = snap.data()!;
        fullName.value = data['fullName'] ?? data['name'] ?? "User";
        email.value = data['email'] ?? "";
        phoneNumber.value = data['phoneNumber'] ?? "";
        status.value = (data['isActive'] == false) ? "Inactive" : "Active";
        customerAccess.value = data['customerAccess'] ?? false;

        // Sync text controllers if not being edited (or just sync on first load)
        if (nameTextController.text != fullName.value) {
          nameTextController.text = fullName.value;
        }
        if (emailTextController.text != email.value) {
          emailTextController.text = email.value;
        }
        if (phoneTextController.text != phoneNumber.value) {
          phoneTextController.text = phoneNumber.value;
        }

        final tenantId = data['tenantId'];
        if (tenantId != null) {
          _listenToTenant(tenantId);
          _listenToJobs(user.uid, tenantId);
        }
      }
    });
  }

  void _listenToTenant(String tenantId) {
    _tenantSub?.cancel();
    _tenantSub = _db.collection('tenants').doc(tenantId).snapshots().listen((
      snap,
    ) {
      if (snap.exists) {
        companyName.value = snap.data()?['businessName'] ?? "Our Company";
      }
    });
  }

  void _listenToJobs(String userId, String tenantId) {
    _jobsSub?.cancel();
    _jobsSub = _db
        .collection('jobs')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen((snap) {
          int count = 0;
          for (var doc in snap.docs) {
            final assigned = (doc.data()['assignedEmployees'] as List?) ?? [];
            if (assigned.contains(userId)) {
              count++;
            }
          }
          jobsAssigned.value = count;
        });
  }
}
