import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/services/fcm_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class EmployeeNotificationController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final RxList<Map<String, dynamic>> notifications =
      <Map<String, dynamic>>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isDeletingAll = false.obs;
  final RxString filter = 'all'.obs; // 'all', 'unread', 'read'

  @override
  void onInit() {
    super.onInit();
    _listenToNotifications();
  }

  void _listenToNotifications() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      isLoading.value = false;
      return;
    }

    _db
        .collection('employee_notifications')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .listen(
          (snap) {
            List<Map<String, dynamic>> items = snap.docs.map((doc) {
              final data = doc.data();
              return {
                'id': doc.id,
                ...data,
                // Ensure createdAt is in a consistent format for sorting/display
                'createdAtMillis': (data['createdAt'] is Timestamp)
                    ? (data['createdAt'] as Timestamp).millisecondsSinceEpoch
                    : 0,
              };
            }).toList();

            // Sort by createdAt descending
            items.sort(
              (a, b) => (b['createdAtMillis'] as int).compareTo(
                a['createdAtMillis'] as int,
              ),
            );

            notifications.assignAll(items);
            isLoading.value = false;
          },
          onError: (error) {
            debugPrint('Error fetching employee notifications: $error');
            AppSnackbar().show(
              title: "Error",
              message: "Failed to load notifications",
              type: SnackType.error,
            );
            isLoading.value = false;
          },
        );
  }

  List<Map<String, dynamic>> get filteredNotifications {
    if (filter.value == 'unread') {
      return notifications.where((n) => n['isRead'] != true).toList();
    } else if (filter.value == 'read') {
      return notifications.where((n) => n['isRead'] == true).toList();
    }
    return notifications;
  }

  int get unreadCount => notifications.where((n) => n['isRead'] != true).length;

  void setFilter(String val) {
    filter.value = val;
  }

  Future<bool> markAsRead(String notificationId) async {
    try {
      await _db.collection('employee_notifications').doc(notificationId).update(
        {'isRead': true, 'readAt': FieldValue.serverTimestamp()},
      );
      return true;
    } catch (e) {
      debugPrint('Error marking as read: $e');
      AppSnackbar().show(
        title: "Error",
        message: "Failed to sync notification read status: $e",
        type: SnackType.error,
      );
      return false;
    }
  }

  Future<void> markAllAsRead() async {
    try {
      final unread = notifications.where((n) => n['isRead'] != true).toList();
      if (unread.isEmpty) return;

      final batch = _db.batch();
      for (var n in unread) {
        batch.update(_db.collection('employee_notifications').doc(n['id']), {
          'isRead': true,
          'readAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();

      // Clear app badge count
      FCMService.instance.resetBadgeCount();

      AppSnackbar().show(
        title: "Success",
        message: "All notifications marked as read",
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint('Error marking all as read: $e');
    }
  }

  Future<bool> confirmAndDeleteNotification(String notificationId) async {
    try {
      final confirm = await Get.dialog<bool>(
        Builder(
          builder: (dialogCtx) {
            final theme = ThemeConfig(dialogCtx);
            final isDark = theme.isDarkMode;
            return AlertDialog(
              backgroundColor: theme.cardBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: isDark
                    ? BorderSide(color: theme.MstrokeColor)
                    : BorderSide.none,
              ),
              title: Text(
                "Delete Notification",
                style: TextStyle(
                  color: theme.MprimaryText,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Text(
                "Are you sure you want to delete this notification?",
                style: TextStyle(color: theme.MsecondaryText, fontSize: 14),
              ),
              actions: [
                TextButton(
                  onPressed: () => Get.back(result: false),
                  child: Text(
                    "Cancel",
                    style: TextStyle(color: theme.MsecondaryText),
                  ),
                ),
                TextButton(
                  onPressed: () => Get.back(result: true),
                  child: const Text(
                    "Delete",
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );

      if (confirm == true) {
        await _db
            .collection('employee_notifications')
            .doc(notificationId)
            .delete();
        notifications.removeWhere((n) => n['id'] == notificationId);
        AppSnackbar().show(
          title: "Success",
          message: "Notification deleted",
          type: SnackType.success,
        );
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error deleting notification: $e');
      return false;
    }
  }

  Future<void> deleteNotification(String notificationId) async {
    await confirmAndDeleteNotification(notificationId);
  }

  /// Deletes all employee notifications reliably using Firestore batch deletion.
  Future<void> deleteAllNotifications() async {
    if (isDeletingAll.value) return; // double-submit guard

    if (notifications.isEmpty) return;

    // Confirm dialog
    final confirmed = await Get.dialog<bool>(
      Builder(
        builder: (dialogCtx) {
          final theme = ThemeConfig(dialogCtx);
          final isDark = theme.isDarkMode;
          return AlertDialog(
            backgroundColor: theme.cardBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: isDark
                  ? BorderSide(color: theme.MstrokeColor)
                  : BorderSide.none,
            ),
            title: Text(
              "Delete All Notifications",
              style: TextStyle(
                color: theme.MprimaryText,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              "Delete all of your notifications? This cannot be undone.",
              style: TextStyle(color: theme.MsecondaryText, fontSize: 14),
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: Text(
                  "Cancel",
                  style: TextStyle(color: theme.MsecondaryText),
                ),
              ),
              TextButton(
                onPressed: () => Get.back(result: true),
                child: const Text(
                  "Delete All",
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed != true) return;

    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      AppSnackbar().show(
        title: "Error",
        message: "User session not found. Please log in again.",
        type: SnackType.error,
      );
      return;
    }

    isDeletingAll.value = true;
    try {
      // 1. Fetch all notifications for this employee from Firestore
      final snap = await _db
          .collection('employee_notifications')
          .where('userId', isEqualTo: uid)
          .get();

      // Collect all document references to delete (from query + local notifications list)
      final docRefsToDelete = <DocumentReference>{};
      for (final doc in snap.docs) {
        docRefsToDelete.add(doc.reference);
      }
      for (final item in notifications) {
        final id = item['id'];
        if (id is String && id.isNotEmpty) {
          docRefsToDelete.add(_db.collection('employee_notifications').doc(id));
        }
      }

      if (docRefsToDelete.isNotEmpty) {
        // 2. Batch-delete in chunks of 400 (well within Firestore 500 limit)
        const batchLimit = 400;
        WriteBatch currentBatch = _db.batch();
        int opCount = 0;
        final List<WriteBatch> batches = [];

        for (final ref in docRefsToDelete) {
          currentBatch.delete(ref);
          opCount++;
          if (opCount >= batchLimit) {
            batches.add(currentBatch);
            currentBatch = _db.batch();
            opCount = 0;
          }
        }
        if (opCount > 0) {
          batches.add(currentBatch);
        }

        try {
          for (final batch in batches) {
            await batch.commit();
          }
        } catch (batchErr) {
          debugPrint(
            'Batch delete error, falling back to individual deletes: $batchErr',
          );
          await Future.wait(
            docRefsToDelete.map(
              (ref) => ref.delete().catchError((e) {
                debugPrint('Failed to delete doc ${ref.id}: $e');
              }),
            ),
          );
        }
      }

      // 3. Clear local list immediately
      notifications.clear();

      // 4. Reset badge count
      try {
        FCMService.instance.resetBadgeCount();
      } catch (_) {}

      AppSnackbar().show(
        title: "Success",
        message: "All notifications deleted",
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint('Error deleting all notifications: $e');
      AppSnackbar().show(
        title: "Error",
        message: "Failed to delete all notifications. Please try again.",
        type: SnackType.error,
      );
    } finally {
      isDeletingAll.value = false;
    }
  }

  Future<void> handleNotificationClick(
    Map<String, dynamic> notification,
  ) async {
    final notificationId = notification['id']?.toString() ?? '';
    if (notification['isRead'] != true && notificationId.isNotEmpty) {
      final didMarkAsRead = await markAsRead(notificationId);
      if (!didMarkAsRead) return;
    }

    final type = notification['type'] ?? '';
    final requestId = notification['requestId'];
    final jobId = notification['jobId'];

    if (type == 'holiday_request' ||
        type == 'holiday_approved' ||
        type == 'holiday_rejected') {
      Get.toNamed(Routes.holiday);
    } else if (jobId != null || requestId != null) {
      final id = jobId ?? requestId;
      Get.toNamed(Routes.employeeJobDetail, arguments: id);
    }
  }
}
