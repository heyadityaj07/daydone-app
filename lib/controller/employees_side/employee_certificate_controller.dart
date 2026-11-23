import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/model/certificate_request_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../views/profile/certificate/certificate_form_screen.dart';
import '../owner/settings/certificate_controller.dart';

class EmployeeCertificateController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ── Observables ──────────────────────────────────────────────────────────────
  var certificates = <CertificateRequest>[].obs;
  var isLoading = false.obs;
  var selectedFilter = 0.obs; // 0: All, 1: Pending, 2: Completed
  var searchQuery = ''.obs;

  // Feature Flags
  var certificatesEnabled = false.obs;
  var wasteManagementEnabled = false.obs;

  // Single certificate for detail screen
  final Rxn<CertificateRequest> selectedCert = Rxn<CertificateRequest>();
  final RxBool isDetailLoading = false.obs;
  StreamSubscription? _detailSubscription;

  StreamSubscription? _subscription;
  StreamSubscription? _tenantSubscription;

  // ── Getters ──────────────────────────────────────────────────────────────────
  int get totalCount => filteredCertificates.length;

  int get pendingCount => filteredCertificates
      .where(
        (c) => c.status == "draft" || c.status == "awaiting_customer_signature",
      )
      .length;

  int get completedCount => filteredCertificates
      .where((c) => c.status == "completed" || c.status == "sent")
      .length;

  List<CertificateRequest> get filteredCertificates {
    if (!certificatesEnabled.value && !wasteManagementEnabled.value) {
      return [];
    }

    return certificates.where((cert) {
      // If certificates are disabled but waste management is enabled,
      // only show waste transfer notes.
      if (!certificatesEnabled.value && wasteManagementEnabled.value) {
        if (cert.typeName != 'wasteTransfer') return false;
      }
      final matchesSearch =
          cert.customerName.toLowerCase().contains(
            searchQuery.value.toLowerCase(),
          ) ||
          cert.certificateNumber.toLowerCase().contains(
            searchQuery.value.toLowerCase(),
          ) ||
          cert.customerAddress.toLowerCase().contains(
            searchQuery.value.toLowerCase(),
          );

      bool matchesFilter = true;
      if (selectedFilter.value == 1) {
        // Pending: draft or awaiting_customer_signature
        matchesFilter =
            cert.status == "draft" ||
            cert.status == "awaiting_customer_signature";
      } else if (selectedFilter.value == 2) {
        // Completed: completed or sent
        matchesFilter = cert.status == "completed" || cert.status == "sent";
      }

      return matchesSearch && matchesFilter;
    }).toList();
  }

  // ── Lifecycle ─────────────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    _listenToTenantFeatures();
    _startListening();
  }

  @override
  void onClose() {
    _subscription?.cancel();
    _detailSubscription?.cancel();
    _tenantSubscription?.cancel();
    super.onClose();
  }

  // ── Actions ──────────────────────────────────────────────────────────────────
  void _listenToTenantFeatures() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    _tenantSubscription = _firestore
        .collection('tenants')
        .doc(tenantId)
        .snapshots()
        .listen((snap) {
          if (snap.exists) {
            final data = snap.data();
            certificatesEnabled.value =
                data?['features']?['certificatesEnabled'] ?? false;
            wasteManagementEnabled.value =
                data?['features']?['wasteManagementEnabled'] ?? false;
          }
        });
  }

  void _startListening() {
    final user = _auth.currentUser;
    final tenantId = AppPreferences.getTenantId();
    if (user == null || tenantId == null) return;

    isLoading.value = true;

    // Filter by BOTH tenantId and engineerId (current user)
    _subscription = _firestore
        .collection('certificates')
        .where('tenantId', isEqualTo: tenantId)
        .where('engineerId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
          (snapshot) {
            certificates.value = snapshot.docs
                .map((doc) => CertificateRequest.fromFirestore(doc))
                .toList();
            isLoading.value = false;
          },
          onError: (e) {
            debugPrint("Error listening to employee certificates: $e");
            isLoading.value = false;
          },
        );
  }

  void updateSearchQuery(String query) => searchQuery.value = query;

  void viewCertificateDetails(String certId) {
    final cert = certificates.firstWhereOrNull((c) => c.id == certId);
    if (cert == null) return;

    final certController = Get.find<CertificateController>();
    certController.activeCertificateId.value = certId;

    // Ensure the cert is in the CertificateController's list so UI components can find it
    if (!certController.certificateRequests.any((c) => c.id == certId)) {
      certController.certificateRequests.add(cert);
    }

    certController.loadCertificateData(cert);
    Get.to(() => CertificateFormScreen());
  }

  Future<void> refreshCertificates() async {
    _subscription?.cancel();
    _startListening();
  }

  void listenToCertificate(String certId) {
    isDetailLoading.value = true;
    _detailSubscription?.cancel();
    _detailSubscription = _firestore
        .collection('certificates')
        .doc(certId)
        .snapshots()
        .listen(
          (doc) {
            if (doc.exists) {
              selectedCert.value = CertificateRequest.fromFirestore(doc);
            } else {
              selectedCert.value = null;
            }
            isDetailLoading.value = false;
          },
          onError: (e) {
            debugPrint("Error listening to certificate details: $e");
            isDetailLoading.value = false;
          },
        );
  }

  void stopListeningToCertificate() {
    _detailSubscription?.cancel();
    _detailSubscription = null;
    selectedCert.value = null;
  }
}
