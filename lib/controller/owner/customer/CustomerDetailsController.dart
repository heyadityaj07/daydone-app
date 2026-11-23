import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/model/customer_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:get/get.dart';

class CustomerDetailsController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Can be set via constructor cascade OR populated from [Get.arguments].
  Customer? _customer;

  Customer get customer => _customer!;
  set customer(Customer c) {
    _customer = c;
    notes.value = c.notes;
  }

  // Observable reactive state
  var notes = ''.obs;
  var recentJobs = <JobHistoryItem>[].obs;
  var isLoadingJobs = true.obs;

  var totalJobsCount = 0.obs;
  var completedJobsCount = 0.obs;
  var upcomingJobsCount = 0.obs;

  StreamSubscription? _jobsSub;
  StreamSubscription? _countsSub;

  @override
  void onInit() {
    super.onInit();
    if (_customer == null) {
      final args = Get.arguments;
      if (args is Customer) {
        customer = args;
      }
    }
    _loadRecentJobs();
    _loadJobCounts();
  }

  void _loadJobCounts() {
    if (_customer == null) return;
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    _countsSub = _db
        .collection('jobs')
        .where('tenantId', isEqualTo: tenantId)
        .where('customerId', isEqualTo: _customer!.id)
        .snapshots()
        .listen((snap) {
      int total = snap.docs.length;
      int completed = 0;
      int upcoming = 0;
      
      for (var doc in snap.docs) {
        final status = (doc.data()['status'] ?? '').toString().toLowerCase();
        if (status == 'completed' || status == 'paid') {
          completed++;
        } else if (status == 'scheduled' || status == 'pending') {
          upcoming++;
        }
      }
      
      totalJobsCount.value = total;
      completedJobsCount.value = completed;
      upcomingJobsCount.value = upcoming;
    });
  }

  void _loadRecentJobs() {
    if (_customer == null) {
      isLoadingJobs.value = false;
      return;
    }

    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) {
      isLoadingJobs.value = false;
      return;
    }

    isLoadingJobs.value = true;

    _jobsSub = _db
        .collection('jobs')
        .where('tenantId', isEqualTo: tenantId)
        .where('customerId', isEqualTo: _customer!.id)
        .orderBy('scheduledAt', descending: true)
        .limit(5)
        .snapshots()
        .listen(
          (snap) {
            recentJobs.value = snap.docs.map((doc) {
              final data = doc.data();
              final ts = data['scheduledAt'];
              DateTime dt;
              if (ts is Timestamp) {
                dt = ts.toDate();
              } else {
                dt = DateTime.now();
              }
              return JobHistoryItem(
                title: data['title'] ?? data['description'] ?? 'Untitled Job',
                dateTime: dt,
                status: data['status'] ?? 'pending',
              );
            }).toList();
            isLoadingJobs.value = false;
          },
          onError: (e) {
            debugPrint('CustomerDetailsController job load error: $e');
            isLoadingJobs.value = false;
          },
        );
  }

  @override
  void onClose() {
    _jobsSub?.cancel();
    _countsSub?.cancel();
    super.onClose();
  }
}
