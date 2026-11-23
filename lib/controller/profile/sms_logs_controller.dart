import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SmsLogsController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final smsLogs = <Map<String, dynamic>>[].obs;
  final filteredLogs = <Map<String, dynamic>>[].obs;
  final isLoading = true.obs;

  // Filters
  final searchQuery = "".obs;
  final statusFilter = "all".obs;
  final typeFilter = "all".obs;

  // Stats
  final totalSent = 0.obs;
  final deliveredCount = 0.obs;
  final failedCount = 0.obs;
  final queuedCount = 0.obs;

  @override
  void onInit() {
    super.onInit();
    _listenToSmsLogs();

    // Set up workers for filtering
    everAll([
      searchQuery,
      statusFilter,
      typeFilter,
      smsLogs,
    ], (_) => _applyFilters());
  }

  void _listenToSmsLogs() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      isLoading.value = false;
      return;
    }

    _db
        .collection('smsLogs')
        .where('tenantId', isEqualTo: tenantId)
        .orderBy('sentAt', descending: true)
        .limit(100)
        .snapshots()
        .listen(
          (snapshot) {
            smsLogs.value = snapshot.docs.map((doc) {
              final data = doc.data();
              data['id'] = doc.id;
              return data;
            }).toList();

            _updateStats();
            _applyFilters();
            isLoading.value = false;
          },
          onError: (error) {
            isLoading.value = false;
            debugPrint("Error listening to SMS logs: $error");
          },
        );
  }

  void _updateStats() {
    totalSent.value = smsLogs.length;

    deliveredCount.value = smsLogs.where((log) {
      final status = (log['status'] as String?)?.toLowerCase() ?? "";
      return status == "accepted" || status == "delivered" || status == "sent";
    }).length;

    failedCount.value = smsLogs.where((log) {
      final status = (log['status'] as String?)?.toLowerCase() ?? "";
      return status == "failed" || status == "unaccepted" || status == "undelivered";
    }).length;

    queuedCount.value = smsLogs.where((log) {
      final status = (log['status'] as String?)?.toLowerCase() ?? "";
      return status == "pending" || status == "queued";
    }).length;
  }

  void _applyFilters() {
    final query = searchQuery.value.trim().toLowerCase();
    final status = statusFilter.value.trim().toLowerCase();
    final type = typeFilter.value.trim().toLowerCase();

    filteredLogs.value = smsLogs.where((log) {
      final customerName =
          (log['customerName'] as String?)?.toLowerCase() ?? "";
      final jobId = (log['jobId'] as String?)?.toLowerCase() ?? "";
      final phone = (log['customerPhone'] as String?)?.toLowerCase() ?? "";
      final message = (log['message'] as String?)?.toLowerCase() ?? "";
      final logStatus = (log['status'] as String?)?.toLowerCase() ?? "";
      final messageType = (log['messageType'] as String?)?.toLowerCase() ?? "";

      final matchesSearch = query.isEmpty ||
          customerName.contains(query) ||
          jobId.contains(query) ||
          phone.contains(query) ||
          message.contains(query);

      bool matchesStatus = true;
      if (status != "all") {
        if (status == "delivered" || status == "sent" || status == "accepted") {
          matchesStatus = logStatus == "accepted" ||
              logStatus == "delivered" ||
              logStatus == "sent";
        } else if (status == "failed") {
          matchesStatus = logStatus == "failed" ||
              logStatus == "unaccepted" ||
              logStatus == "undelivered";
        } else if (status == "queued" || status == "pending") {
          matchesStatus = logStatus == "queued" || logStatus == "pending";
        } else {
          matchesStatus = logStatus == status;
        }
      }

      bool matchesType = true;
      if (type != "all") {
        if (type == "quotation" || type == "quote") {
          matchesType = messageType == "quotation" || messageType == "quote";
        } else {
          matchesType = messageType == type;
        }
      }

      return matchesSearch && matchesStatus && matchesType;
    }).toList();
  }

  String getMessageTypeLabel(String? type) {
    if (type == null) return "General";
    switch (type) {
      case "payment_reminder":
        return "Payment Reminder";
      case "quotation":
        return "Quotation";
      case "invoice":
        return "Invoice";
      default:
        return "General";
    }
  }

  Color getStatusColor(String? status) {
    final s = status?.toLowerCase() ?? "";
    if (s == "accepted" || s == "sent" || s == "delivered") {
      return const Color(0xFF2E7D32); // Green
    } else if (s == "failed" || s == "unaccepted") {
      return const Color(0xFFD32F2F); // Red
    } else if (s == "pending" || s == "queued") {
      return const Color(0xFFF9A825); // Yellow/Gold
    }
    return Colors.grey;
  }

  Color getStatusBgColor(String? status, bool isDarkMode) {
    final s = status?.toLowerCase() ?? "";
    if (s == "accepted" || s == "sent" || s == "delivered") {
      return isDarkMode ? const Color(0xFF1B2E1E) : const Color(0xFFE8F5E9);
    } else if (s == "failed" || s == "unaccepted") {
      return isDarkMode ? const Color(0xFF3E1F1F) : const Color(0xFFFFEBEE);
    } else if (s == "pending" || s == "queued") {
      return isDarkMode ? const Color(0xFF332B14) : const Color(0xFFFFF9C4);
    }
    return isDarkMode ? Colors.grey[800]! : Colors.grey[100]!;
  }
}
