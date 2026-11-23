import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

class SubscriptionStatus {
  final bool loading;
  final bool isAllowed;
  final String? reason;
  final int daysLeft;
  final String? businessName;
  final String plan; // 'free', 'trade', 'pro'

  SubscriptionStatus({
    this.loading = true,
    this.isAllowed = false,
    this.reason,
    this.daysLeft = 0,
    this.businessName,
    this.plan = 'free',
  });

  factory SubscriptionStatus.initial() => SubscriptionStatus(loading: true);

  factory SubscriptionStatus.allowed({
    int daysLeft = 999,
    String? businessName,
    String? reason,
    String plan = 'free',
  }) => SubscriptionStatus(
    loading: false,
    isAllowed: true,
    daysLeft: daysLeft,
    businessName: businessName,
    reason: reason,
    plan: plan,
  );

  factory SubscriptionStatus.blocked({
    required String reason,
    int daysLeft = 0,
    String? businessName,
    String plan = 'free',
  }) => SubscriptionStatus(
    loading: false,
    isAllowed: false,
    reason: reason,
    daysLeft: daysLeft,
    businessName: businessName,
    plan: plan,
  );
}

class SubscriptionController extends GetxController {
  final _db = FirebaseFirestore.instance;
  final status = SubscriptionStatus.initial().obs;
  StreamSubscription? _subscription;

  String? _currentTenantId;

  @override
  void onInit() {
    super.onInit();
    _initListener();
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }

  static SubscriptionStatus calculateStatus(Map<String, dynamic> data) {
    final businessName = data['businessName'] as String?;
    final now = DateTime.now();
    final expiresAt = _parseDate(data['expiresAt']);
    final subStatus = data['subscriptionStatus'] as String?;
    final planType = data['planType'] as String?;

    // Calculate days left
    int daysLeft = 0;
    if (expiresAt != null) {
      daysLeft = expiresAt.difference(now).inDays;
    }

    final plan = (planType ?? 'free').toLowerCase();

    // 1. Payment Failed check
    if (subStatus == 'past_due' || subStatus == 'unpaid') {
      return SubscriptionStatus.blocked(
        reason: 'payment_failed',
        daysLeft: daysLeft,
        businessName: businessName,
        plan: plan,
      );
    }

    // 2. Trial Logic
    if (plan == 'trial') {
      if (expiresAt != null && expiresAt.isAfter(now)) {
        return SubscriptionStatus.allowed(
          daysLeft: daysLeft,
          businessName: businessName,
          plan: 'pro', // Trial gives Pro access
        );
      } else {
        return SubscriptionStatus.blocked(
          reason: 'trial_expired',
          daysLeft: daysLeft,
          businessName: businessName,
          plan: 'free',
        );
      }
    }

    // 3. Cancelled Plan
    if (subStatus == 'cancelled') {
      if (expiresAt != null && expiresAt.isAfter(now)) {
        return SubscriptionStatus.allowed(
          daysLeft: daysLeft,
          businessName: businessName,
          plan: plan,
        );
      } else {
        return SubscriptionStatus.blocked(
          reason: 'cancelled',
          daysLeft: daysLeft,
          businessName: businessName,
          plan: 'free',
        );
      }
    }

    // 4. Active Standard Subscription
    if (subStatus == 'active') {
      return SubscriptionStatus.allowed(
        daysLeft: daysLeft,
        businessName: businessName,
        plan: plan,
      );
    }

    // Fallback
    return SubscriptionStatus.blocked(
      reason: 'no_subscription',
      daysLeft: daysLeft,
      businessName: businessName,
      plan: 'free',
    );
  }

  static DateTime? _parseDate(dynamic timestampField) {
    if (timestampField == null) return null;
    if (timestampField is Timestamp) return timestampField.toDate();
    if (timestampField is String) return DateTime.tryParse(timestampField);
    return null;
  }

  Future<SubscriptionStatus> getTenantStatus(String tenantId) async {
    try {
      final doc = await _db.collection('tenants').doc(tenantId).get();
      if (!doc.exists)
        return SubscriptionStatus.blocked(reason: 'no_tenant_data');
      return calculateStatus(doc.data()!);
    } catch (e) {
      return SubscriptionStatus.blocked(reason: 'error');
    }
  }

  void _initListener() {
    final tenantId = AppPreferences.getTenantId();
    final role = AppPreferences.getRole();

    if (tenantId == null || tenantId.isEmpty) {
      status.value = SubscriptionStatus.blocked(reason: 'no_tenant');
      return;
    }

    // Bypass for System Admin if applicable
    if (role?.toLowerCase() == 'admin' ||
        role?.toLowerCase() == 'system_admin') {
      status.value = SubscriptionStatus.allowed(
        reason: 'admin_bypass',
        businessName: "System Admin",
      );
      return;
    }

    _currentTenantId = tenantId;

    _subscription?.cancel();
    _subscription = _db
        .collection('tenants')
        .doc(tenantId)
        .snapshots()
        .listen(
          (docSnap) {
            if (!docSnap.exists) {
              status.value = SubscriptionStatus.blocked(
                reason: 'no_tenant_data',
              );
              return;
            }

            status.value = calculateStatus(docSnap.data()!);
          },
          onError: (error) {
            debugPrint("Subscription check failed: $error");
            status.value = SubscriptionStatus.blocked(reason: 'error');
          },
        );
  }

  /// Helper to check if a feature is enabled for the current plan
  bool isFeatureEnabled(String featureKey) {
    final currentPlan = status.value.plan;

    // Hierarchy: Pro > Trade > Free
    switch (featureKey) {
      case 'recurring_jobs':
      case 'team_assignment':
      case 'mobile_updates':
      case 'job_confirmations':
      case 'unlimited_jobs':
        return currentPlan == 'trade' || currentPlan == 'pro';
      case 'customer_reschedule':
      case 'bulk_invoice':
      case 'productivity_reporting':
        return currentPlan == 'pro';
      default:
        return true; // Basic features
    }
  }

  bool get isPro => status.value.plan == 'pro';
  bool get isTrade =>
      status.value.plan == 'trade' || status.value.plan == 'pro';
  bool get isFree => status.value.plan == 'free';

  void refreshStatus() {
    status.value = SubscriptionStatus.initial();
    _initListener();
  }
}
