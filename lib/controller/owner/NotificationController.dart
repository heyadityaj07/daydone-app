import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/controller/owner/customer/customerscontroller.dart';
import 'package:day_done/controller/owner/main_nav_controller.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/services/fcm_service.dart';
import 'package:day_done/services/payment_identity_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class NotificationController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final RxList<Map<String, dynamic>> notifications =
      <Map<String, dynamic>>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isDeletingAll = false.obs;
  final RxString filter = 'all'.obs; // 'all', 'unread', 'read'
  final RxString userRole = (AppPreferences.getRole() ?? '').obs;
  final RxBool showOverdue = AppPreferences.getShowOverdueNotifications().obs;

  final Set<String> _pendingDeletedIds = <String>{};

  @override
  void onInit() {
    super.onInit();
    _listenToNotifications();
  }

  void _listenToNotifications() {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      isLoading.value = false;
      return;
    }

    _db
        .collection('notifications')
        .doc(tenantId)
        .snapshots()
        .listen(
          (docSnap) {
            if (docSnap.exists) {
              final data = docSnap.data();
              if (data != null && data['notifications'] != null) {
                List<dynamic> notifList = data['notifications'];
                List<Map<String, dynamic>> sorted = notifList
                    .asMap()
                    .entries
                    .map((entry) {
                      final map = Map<String, dynamic>.from(entry.value);
                      // Ensure every notification has an 'id' field for markAsRead/delete
                      if (!map.containsKey('id') ||
                          map['id'] == null ||
                          map['id'].toString().trim().isEmpty) {
                        map['id'] =
                            'notif_${entry.key}_${map['createdAt'] ?? entry.key}';
                      }
                      map['isRead'] = _isNotificationRead(map);
                      // Store original Firestore array index so markAsRead can find
                      // the exact entry without needing timestamp or id matching.
                      map['_firestoreIndex'] = entry.key;
                      return map;
                    })
                    .where((map) {
                      final id = map['id']?.toString() ?? '';
                      return !_pendingDeletedIds.contains(id);
                    })
                    .toList();

                // Sort by createdAt descending safely handling Timestamp, int, or String
                sorted.sort((a, b) {
                  int timeA =
                      _parseTimestampMillis(
                        a['createdAt'] ?? a['createdAtMillis'],
                      ) ??
                      0;
                  int timeB =
                      _parseTimestampMillis(
                        b['createdAt'] ?? b['createdAtMillis'],
                      ) ??
                      0;
                  return timeB.compareTo(timeA);
                });

                notifications.assignAll(sorted);
              } else {
                notifications.clear();
              }
            } else {
              notifications.clear();
            }
            isLoading.value = false;
          },
          onError: (error) {
            debugPrint('Error fetching notifications: $error');
            AppSnackbar().show(
              title: "Error",
              message: "Failed to load notifications",
              type: SnackType.error,
            );
            isLoading.value = false;
          },
        );
  }

  List<Map<String, dynamic>> get _roleFilteredNotifications {
    final role = AppPreferences.getRole()?.toLowerCase();
    final uid = _auth.currentUser?.uid;

    List<Map<String, dynamic>> baseList = notifications;

    if (!showOverdue.value) {
      baseList = baseList.where((n) {
        final type = n['type'] as String?;
        return type != 'job_overdue' && type != 'task_overdue';
      }).toList();
    }

    // 1. Role-based filtering for Employees
    if (role == 'employee') {
      const employeeRelevantTypes = [
        'job_assigned',
        'job_updated',
        'job_allocated',
        'holiday_approved',
        'holiday_rejected',
        'task_completed',
        'task_overdue',
        'job_completed',
        'job_started',
        'job_created',
      ];

      baseList = notifications.where((n) {
        final type = n['type'] as String?;
        if (!employeeRelevantTypes.contains(type)) return false;

        // If it has specific employee metadata, ensure it matches this employee
        final metadata = n['metadata'] as Map?;
        if (metadata != null) {
          final targetEmployeeId =
              metadata['employeeId'] ??
              metadata['recipientId'] ??
              metadata['assignedTo'];
          if (targetEmployeeId != null && targetEmployeeId != uid) {
            return false;
          }

          // For job_assigned/updated, it might be a list
          final employeeIds = metadata['employeeIds'] as List?;
          if (employeeIds != null && !employeeIds.contains(uid)) {
            return false;
          }
        }

        return true;
      }).toList();
    }
    return baseList;
  }

  List<Map<String, dynamic>> get filteredNotifications {
    final baseList = _roleFilteredNotifications;

    // 2. Read/Unread filtering
    if (filter.value == 'unread') {
      return baseList.where((n) => !_isNotificationRead(n)).toList();
    } else if (filter.value == 'read') {
      return baseList.where(_isNotificationRead).toList();
    }
    return baseList;
  }

  // Total unread across ALL notifications (not filtered), used for the home badge
  int get unreadCount =>
      notifications.where((n) => !_isNotificationRead(n)).length;

  // Stable counts for the chips
  int get allCount => _roleFilteredNotifications.length;

  int get unreadCountForRole =>
      _roleFilteredNotifications.where((n) => !_isNotificationRead(n)).length;

  int get readCountForRole =>
      _roleFilteredNotifications.where(_isNotificationRead).length;

  // Unread count within the current filtered list (kept for compatibility)
  int get filteredUnreadCount =>
      filteredNotifications.where((n) => !_isNotificationRead(n)).length;

  void setFilter(String val) {
    filter.value = val;
  }

  void toggleOverdueNotifications(bool value) {
    showOverdue.value = value;
    AppPreferences.setShowOverdueNotifications(value);
  }

  int? _parseTimestampMillis(dynamic val) {
    if (val == null) return null;
    if (val is int) return val;
    if (val is Timestamp) return val.millisecondsSinceEpoch;
    if (val is DateTime) return val.millisecondsSinceEpoch;
    if (val is String) {
      final parsed = int.tryParse(val);
      if (parsed != null) return parsed;
      final dt = DateTime.tryParse(val);
      if (dt != null) return dt.millisecondsSinceEpoch;
    }
    return null;
  }

  bool _isNotificationRead(Map<String, dynamic> notification) =>
      notification['isRead'] == true || notification['read'] == true;

  bool _isSameNotification(
    Map<String, dynamic> rawNotif,
    dynamic targetId, [
    Map<String, dynamic>? targetNotif,
  ]) {
    final rawId = rawNotif['id']?.toString();
    final targetIdStr = targetId?.toString();

    if (rawId != null &&
        rawId.isNotEmpty &&
        targetIdStr != null &&
        targetIdStr.isNotEmpty) {
      if (rawId == targetIdStr) return true;
    }

    if (targetNotif != null) {
      final tId = targetNotif['id']?.toString();
      if (rawId != null && rawId.isNotEmpty && tId != null && tId.isNotEmpty) {
        if (rawId == tId) return true;
      }

      final rawCreated = _parseTimestampMillis(
        rawNotif['createdAt'] ?? rawNotif['createdAtMillis'],
      );
      final targetCreated = _parseTimestampMillis(
        targetNotif['createdAt'] ?? targetNotif['createdAtMillis'],
      );

      final rawTitle = (rawNotif['title'] ?? '').toString().trim();
      final targetTitle = (targetNotif['title'] ?? '').toString().trim();

      final rawMsg = (rawNotif['message'] ?? rawNotif['body'] ?? '')
          .toString()
          .trim();
      final targetMsg = (targetNotif['message'] ?? targetNotif['body'] ?? '')
          .toString()
          .trim();

      if (rawCreated != null &&
          targetCreated != null &&
          rawCreated == targetCreated) {
        return true;
      }

      if (rawTitle.isNotEmpty &&
          targetTitle.isNotEmpty &&
          rawTitle == targetTitle) {
        if (targetMsg.isEmpty ||
            rawMsg == targetMsg ||
            rawMsg.contains(targetMsg) ||
            targetMsg.contains(rawMsg)) {
          return true;
        }
      }
    }
    return false;
  }

  Future<bool> markAsRead(dynamic target) async {
    if (target == null) return false;

    // ─── Extract target notification map ───────────────────────────────
    Map<String, dynamic> notif;
    if (target is Map) {
      notif = Map<String, dynamic>.from(target);
    } else {
      // target is a String id – find the matching notif in local list
      final found = notifications.firstWhereOrNull(
        (n) => n['id']?.toString() == target.toString(),
      );
      if (found == null) return false;
      notif = Map<String, dynamic>.from(found);
    }

    if (_isNotificationRead(notif)) return true;

    final notifId = notif['id']?.toString() ?? '';
    final previousRead = notif['isRead'];
    final previousReadAlias = notif['read'];
    final previousReadAt = notif['readAt'];
    // ─── 1. Optimistic local update ─────────────────────────────────────
    final localIndex = notifications.indexWhere(
      (n) => n['id']?.toString() == notifId,
    );
    if (localIndex != -1) {
      final updated = Map<String, dynamic>.from(notifications[localIndex]);
      updated['isRead'] = true;
      updated['read'] = true;
      updated['readAt'] = DateTime.now().millisecondsSinceEpoch;
      notifications[localIndex] = updated;
      notifications.refresh();
    }

    // ─── 2. Firestore update ────────────────────────────────────────────
    try {
      final tenantId = AppPreferences.getTenantId();
      if (tenantId == null || tenantId.isEmpty) {
        throw StateError('Tenant session is not available.');
      }

      final docRef = _db.collection('notifications').doc(tenantId);
      final didUpdate = await _db.runTransaction<bool>((transaction) async {
        final docSnap = await transaction.get(docRef);
        final data = docSnap.data();
        final rawNotifications = data?['notifications'];
        if (!docSnap.exists || rawNotifications is! List) return false;

        final notifs = List<dynamic>.from(rawNotifications);
        var matchedIndex = -1;
        final storedIndex = notif['_firestoreIndex'];
        if (storedIndex is int &&
            storedIndex >= 0 &&
            storedIndex < notifs.length &&
            notifs[storedIndex] is Map &&
            _matchesNotificationIdentity(
              Map<String, dynamic>.from(notifs[storedIndex] as Map),
              notif,
            )) {
          matchedIndex = storedIndex;
        }

        if (matchedIndex == -1) {
          for (var i = 0; i < notifs.length; i++) {
            if (notifs[i] is Map &&
                _matchesNotificationIdentity(
                  Map<String, dynamic>.from(notifs[i] as Map),
                  notif,
                )) {
              matchedIndex = i;
              break;
            }
          }
        }

        if (matchedIndex == -1 || notifs[matchedIndex] is! Map) return false;
        final rawMap = Map<String, dynamic>.from(notifs[matchedIndex] as Map);
        rawMap['isRead'] = true;
        rawMap['read'] = true;
        rawMap['readAt'] = DateTime.now().millisecondsSinceEpoch;
        notifs[matchedIndex] = rawMap;
        transaction.update(docRef, {'notifications': notifs});
        return true;
      });

      if (!didUpdate) {
        throw StateError('Could not find the notification to update.');
      }
      return true;
    } catch (e) {
      debugPrint('Error marking as read: $e');
      final currentLocalIndex = notifications.indexWhere(
        (n) => n['id']?.toString() == notifId,
      );
      if (currentLocalIndex != -1) {
        final reverted = Map<String, dynamic>.from(
          notifications[currentLocalIndex],
        );
        if (notif.containsKey('isRead')) {
          reverted['isRead'] = previousRead;
        } else {
          reverted.remove('isRead');
        }
        if (notif.containsKey('read')) {
          reverted['read'] = previousReadAlias;
        } else {
          reverted.remove('read');
        }
        if (notif.containsKey('readAt')) {
          reverted['readAt'] = previousReadAt;
        } else {
          reverted.remove('readAt');
        }
        notifications[currentLocalIndex] = reverted;
        notifications.refresh();
      }
      AppSnackbar().show(
        title: "Error",
        message: "Failed to sync notification read status: $e",
        type: SnackType.error,
      );
      return false;
    }
  }

  bool _matchesNotificationIdentity(
    Map<String, dynamic> rawNotification,
    Map<String, dynamic> targetNotification,
  ) {
    final targetId = targetNotification['id']?.toString() ?? '';
    final rawId = rawNotification['id']?.toString() ?? '';
    final hasSyntheticId = targetId.startsWith('notif_');
    if (!hasSyntheticId && targetId.isNotEmpty && rawId.isNotEmpty) {
      return rawId == targetId;
    }

    final targetCreatedAt = _parseTimestampMillis(
      targetNotification['createdAt'] ?? targetNotification['createdAtMillis'],
    );
    final rawCreatedAt = _parseTimestampMillis(
      rawNotification['createdAt'] ?? rawNotification['createdAtMillis'],
    );
    final targetType = targetNotification['type']?.toString() ?? '';
    final rawType = rawNotification['type']?.toString() ?? '';
    final targetTitle = (targetNotification['title'] ?? '').toString().trim();
    final rawTitle = (rawNotification['title'] ?? '').toString().trim();
    final targetMessage =
        (targetNotification['message'] ?? targetNotification['body'] ?? '')
            .toString()
            .trim();
    final rawMessage =
        (rawNotification['message'] ?? rawNotification['body'] ?? '')
            .toString()
            .trim();

    if (targetCreatedAt != null && rawCreatedAt != null) {
      return targetCreatedAt == rawCreatedAt &&
          targetType == rawType &&
          targetTitle == rawTitle &&
          targetMessage == rawMessage;
    }

    return targetType.isNotEmpty &&
        targetTitle.isNotEmpty &&
        targetType == rawType &&
        targetTitle == rawTitle &&
        targetMessage == rawMessage;
  }

  Future<void> markAllAsRead() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    // 1. Optimistically update local state
    for (int i = 0; i < notifications.length; i++) {
      final item = Map<String, dynamic>.from(notifications[i]);
      item['isRead'] = true;
      item['read'] = true;
      item['readAt'] ??= now;
      notifications[i] = item;
    }
    notifications.refresh();

    try {
      String? tenantId = AppPreferences.getTenantId();
      if (tenantId == null || tenantId.isEmpty) return;

      final docRef = _db.collection('notifications').doc(tenantId);
      final docSnap = await docRef.get();

      if (docSnap.exists) {
        final data = docSnap.data();
        if (data != null && data['notifications'] != null) {
          List<dynamic> notifs = List.from(data['notifications']);
          for (int i = 0; i < notifs.length; i++) {
            if (notifs[i] is Map) {
              final map = Map<String, dynamic>.from(notifs[i]);
              map['isRead'] = true;
              map['read'] = true;
              if (map['readAt'] == null) {
                map['readAt'] = now;
              }
              notifs[i] = map;
            }
          }
          await docRef.update({'notifications': notifs});

          // Clear app badge count
          FCMService.instance.resetBadgeCount();

          AppSnackbar().show(
            title: "Success",
            message: "All notifications marked as read",
            type: SnackType.success,
          );
        }
      }
    } catch (e) {
      debugPrint('Error marking all as read: $e');
      AppSnackbar().show(
        title: "Error",
        message: "Failed to update notifications",
        type: SnackType.error,
      );
    }
  }

  /// Deletes all owner/manager notifications using a client-side transaction.
  /// Takes a cutoff at start, keeps items created AFTER the cutoff (race-safe).
  /// Does NOT touch employee_notifications or call any Cloud Function.
  Future<void> deleteAllNotifications() async {
    if (isDeletingAll.value) return; // double-submit guard
    if (notifications.isEmpty) return;

    final context = Get.context;
    if (context == null) return;

    // Confirm dialog
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Delete All Notifications"),
        content: const Text(
          "Delete all of your notifications? This cannot be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              "Delete All",
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    isDeletingAll.value = true;
    try {
      // Cutoff taken at start — notifications arriving AFTER this are kept.
      final cutoffMs = DateTime.now().millisecondsSinceEpoch;

      final docRef = _db.collection('notifications').doc(tenantId);
      await _db.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        if (!snap.exists) return;
        final data = snap.data();
        if (data == null || data['notifications'] == null) return;

        final List<dynamic> rawList = List.from(data['notifications']);
        // Keep only notifications created after the cutoff
        final List<dynamic> kept = rawList.where((item) {
          if (item is! Map) return false;
          final ts = _parseTimestampMillis(
            item['createdAt'] ?? item['createdAtMillis'],
          );
          return ts != null && ts > cutoffMs;
        }).toList();

        tx.update(docRef, {'notifications': kept});
      });

      // Snapshot listener will update the local list automatically.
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

  bool _isDeletingDialogShowing = false;

  /// Build a clean Firestore-safe copy of a notification map
  /// (strips client-only keys like _firestoreIndex, and auto-generated id prefix)
  Map<String, dynamic> _toFirestoreMap(Map<String, dynamic> notification) {
    final clean = Map<String, dynamic>.from(notification);
    clean.remove('_firestoreIndex');
    // Remove auto-generated id (starts with 'notif_') — not in Firestore
    final id = clean['id']?.toString() ?? '';
    if (id.startsWith('notif_')) {
      clean.remove('id');
    }
    return clean;
  }

  Future<void> deleteNotification(Map<String, dynamic> notification) async {
    if (_isDeletingDialogShowing) return;
    _isDeletingDialogShowing = true;

    final targetId = notification['id']?.toString() ?? '';
    final firestoreIndex = notification['_firestoreIndex'] as int?;
    debugPrint(
      '[NotificationController] DELETE START — id=$targetId firestoreIndex=$firestoreIndex',
    );

    try {
      final context = Get.context;
      if (context == null) {
        debugPrint('[NotificationController] DELETE ABORTED — context is null');
        _isDeletingDialogShowing = false;
        return;
      }

      bool? confirm = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text("Delete Notification"),
          content: const Text(
            "Are you sure you want to delete this notification?",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text("Delete", style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      );

      _isDeletingDialogShowing = false;
      if (confirm != true) {
        debugPrint('[NotificationController] DELETE CANCELLED by user');
        return;
      }

      String? tenantId = AppPreferences.getTenantId();
      if (tenantId == null || tenantId.isEmpty) {
        debugPrint(
          '[NotificationController] DELETE ABORTED — tenantId is null',
        );
        return;
      }

      // Suppress this id from re-appearing in snapshot updates
      if (targetId.isNotEmpty) {
        _pendingDeletedIds.add(targetId);
        debugPrint(
          '[NotificationController] Added $targetId to pendingDeletedIds',
        );
      }

      // 1. Optimistically update local state IMMEDIATELY
      notifications.removeWhere(
        (n) => _isSameNotification(n, targetId, notification),
      );
      notifications.refresh();
      debugPrint(
        '[NotificationController] Local state updated — ${notifications.length} notifications remain',
      );

      AppSnackbar().show(
        title: "Success",
        message: "Notification deleted",
        type: SnackType.success,
      );

      final docRef = _db.collection('notifications').doc(tenantId);

      // 2. Primary: Read full list, remove by index (most reliable — no map-match issues)
      debugPrint(
        '[NotificationController] Attempting index-based Firestore delete (index=$firestoreIndex)',
      );
      bool deletedSuccessfully = false;
      try {
        final docSnap = await docRef.get();
        if (docSnap.exists) {
          final data = docSnap.data();
          if (data != null && data['notifications'] != null) {
            final List<dynamic> rawList = List.from(data['notifications']);
            debugPrint(
              '[NotificationController] Firestore has ${rawList.length} notifications',
            );

            List<dynamic> updated;
            if (firestoreIndex != null &&
                firestoreIndex >= 0 &&
                firestoreIndex < rawList.length) {
              // Most reliable: remove by original array index
              updated = List.from(rawList)..removeAt(firestoreIndex);
              debugPrint(
                '[NotificationController] Removed by index $firestoreIndex',
              );
              deletedSuccessfully = true;
            } else {
              // Fallback: match by id or content
              debugPrint(
                '[NotificationController] Index not available, falling back to content match',
              );
              bool removed = false;
              updated = [];
              final cleanTarget = _toFirestoreMap(notification);
              for (var item in rawList) {
                if (item is Map && !removed) {
                  final map = Map<String, dynamic>.from(item);
                  final itemId = map['id']?.toString() ?? '';
                  if ((targetId.isNotEmpty &&
                          !targetId.startsWith('notif_') &&
                          itemId == targetId) ||
                      _isSameNotification(map, targetId, cleanTarget)) {
                    removed = true;
                    debugPrint(
                      '[NotificationController] Matched by content/id, removing',
                    );
                    continue;
                  }
                }
                updated.add(item);
              }
              deletedSuccessfully = removed;
              if (!removed) {
                debugPrint(
                  '[NotificationController] WARNING: Could not find notification in Firestore list',
                );
              }
            }

            if (deletedSuccessfully) {
              await docRef.update({'notifications': updated});
              debugPrint(
                '[NotificationController] Firestore updated — ${updated.length} notifications remain',
              );
            }
          }
        }
      } catch (firestoreError) {
        debugPrint(
          '[NotificationController] Firestore delete error: $firestoreError',
        );
        // Last resort: try arrayRemove with clean map
        try {
          final cleanMap = _toFirestoreMap(notification);
          debugPrint(
            '[NotificationController] Trying arrayRemove fallback with clean map: $cleanMap',
          );
          await docRef.update({
            'notifications': FieldValue.arrayRemove([cleanMap]),
          });
          debugPrint('[NotificationController] arrayRemove fallback succeeded');
          deletedSuccessfully = true;
        } catch (arrayRemoveError) {
          debugPrint(
            '[NotificationController] arrayRemove fallback also failed: $arrayRemoveError',
          );
        }
      }

      if (targetId.isNotEmpty) {
        _pendingDeletedIds.remove(targetId);
        debugPrint(
          '[NotificationController] Removed $targetId from pendingDeletedIds. deletedSuccessfully=$deletedSuccessfully',
        );
      }

      if (!deletedSuccessfully) {
        debugPrint(
          '[NotificationController] WARNING: Notification may NOT have been deleted from Firestore. It may reappear after restart.',
        );
      }
    } catch (e) {
      debugPrint(
        '[NotificationController] UNEXPECTED ERROR deleting notification: $e',
      );
      if (targetId.isNotEmpty) {
        _pendingDeletedIds.remove(targetId);
      }

      // Restore notification in local state if something went wrong
      if (!notifications.any(
        (n) => _isSameNotification(n, targetId, notification),
      )) {
        notifications.add(notification);
        notifications.refresh();
        debugPrint(
          '[NotificationController] Restored notification to local state due to error',
        );
      }

      AppSnackbar().show(
        title: "Error",
        message: "Failed to delete notification",
        type: SnackType.error,
      );
    } finally {
      _isDeletingDialogShowing = false;
    }
  }

  bool isClickable(Map<String, dynamic> notification) {
    const clickableTypes = [
      'job_assigned',
      'job_updated',
      'job_created',
      'job_completed',
      'job_started',
      'job_cancelled',
      'job_overdue',
      'job_paid',
      'task_completed',
      'task_overdue',
      'quotation_accepted',
      'quotation_rejected',
      'payment_received',
      'payment_verification_required',
      'payment_verified',
      'payment_rejected',
      'invoice_viewed',
      'customer_added',
      'employee_joined',
      'role_update',
      'manager_role_changed',
      'new_enquiry',
      'holiday_request',
      'holiday_approved',
      'holiday_rejected',
    ];
    final type = notification['type'];
    if (type == 'new_enquiry' ||
        type == 'customer_added' ||
        type == 'employee_joined' ||
        type == 'role_update' ||
        type == 'manager_role_changed') {
      return clickableTypes.contains(type);
    }

    return clickableTypes.contains(type) && notification['metadata'] != null;
  }

  Future<void> handleNotificationClick(
    Map<String, dynamic> notification,
  ) async {
    if (!_isNotificationRead(notification)) {
      final didMarkAsRead = await markAsRead(notification);
      if (!didMarkAsRead) return;
    }

    String type = notification['type'] ?? '';
    Map<String, dynamic> metadata = Map<String, dynamic>.from(
      notification['metadata'] ?? {},
    );

    if (type == 'payment_verification_required') {
      // payment_verification_required?
      // For now, let's navigate to job details or handle specifically
    }

    // Job-related
    const jobTypes = [
      'job_assigned',
      'job_updated',
      'job_created',
      'job_completed',
      'job_started',
      'job_cancelled',
      'job_overdue',
      'job_paid',
      'task_completed',
      'task_overdue',
      'quotation_accepted',
      'quotation_rejected',
      'payment_received',
      'payment_verified',
      'payment_rejected',
      'payment_verification_required',
    ];

    // Safely extract jobId from any potential location
    String? extractedJobId;
    final possibleSources = [
      metadata['jobId'],
      metadata['jobReference'],
      metadata['job_id'],
      notification['jobId'],
      notification['jobReference'],
      notification['job_id'],
      notification['targetId'],
      metadata['targetId'],
    ];

    for (var src in possibleSources) {
      if (src != null) {
        if (src is Map) {
          final idVal =
              src['id']?.toString() ??
              src['jobId']?.toString() ??
              src.toString();
          if (idVal.trim().isNotEmpty) {
            extractedJobId = idVal.trim();
            break;
          }
        } else {
          final strVal = src.toString().trim();
          if (strVal.isNotEmpty) {
            extractedJobId = strVal;
            break;
          }
        }
      }
    }

    if (extractedJobId != null && extractedJobId.isNotEmpty) {
      Get.toNamed(Routes.jobDetails, arguments: extractedJobId);
      return;
    }

    if (type == 'customer_added') {
      if (Get.isRegistered<MainNavController>()) {
        Get.find<MainNavController>().changeIndex(3);
      }
      if (Get.isRegistered<CustomersController>()) {
        Get.find<CustomersController>().activeTab.value = 'Customers';
      } else {
        final c = Get.put(CustomersController());
        c.activeTab.value = 'Customers';
      }
      Get.until((route) => route.settings.name == Routes.mainNav);
      return;
    }

    if (type == 'employee_joined' ||
        type == 'role_update' ||
        type == 'manager_role_changed') {
      if (Get.isRegistered<MainNavController>()) {
        Get.find<MainNavController>().changeIndex(3);
      }
      if (Get.isRegistered<CustomersController>()) {
        Get.find<CustomersController>().activeTab.value = 'Employees';
      } else {
        final c = Get.put(CustomersController());
        c.activeTab.value = 'Employees';
      }
      Get.until((route) => route.settings.name == Routes.mainNav);
      return;
    }

    if (type == 'new_enquiry') {
      Get.toNamed(Routes.enquire);
      return;
    }

    if (type == 'holiday_approved' || type == 'holiday_rejected') {
      Get.toNamed(Routes.holiday);
      return;
    }

    if (type.contains('holiday')) {
      Get.toNamed(Routes.holidaymanagement);
      return;
    }
  }

  Future<void> handleVerifyPayment({
    required String jobId,
    required int recordIndex,
    required bool approve,
    required double amount,
    String? rejectionReason,
  }) async {
    try {
      DocumentReference jobRef = _db.collection('jobs').doc(jobId);
      DocumentSnapshot jobSnap = await jobRef.get();

      if (!jobSnap.exists) {
        throw Exception('Job not found');
      }

      Map<String, dynamic> jobData = jobSnap.data() as Map<String, dynamic>;
      List<dynamic> paymentRecords = List.from(jobData['paymentRecords'] ?? []);

      if (recordIndex >= paymentRecords.length) {
        throw Exception('Payment record not found');
      }

      String uid = _auth.currentUser?.uid ?? '';

      if (approve) {
        final recordMap = Map<String, dynamic>.from(paymentRecords[recordIndex]);
        if (recordMap['paymentRecordId'] == null ||
            recordMap['paymentRecordId'].toString().isEmpty) {
          recordMap['paymentRecordId'] =
              PaymentIdentityService.createPaymentRecordId('pay');
        }
        paymentRecords[recordIndex] = {
          ...recordMap,
          'status': 'verified',
          'verifiedAt': Timestamp.now(),
          'verifiedBy': uid,
        };

        double currentAmountPaid = (jobData['amountPaid'] ?? 0).toDouble();
        double newAmountPaid = currentAmountPaid + amount;
        double totalAmount = (jobData['totalAmount'] ?? 0).toDouble();
        double newRemainingAmount = totalAmount - newAmountPaid;

        String newPaymentStatus = 'partial';
        if (newRemainingAmount <= 0) {
          newPaymentStatus = 'paid';
        } else if (newAmountPaid > 0) {
          newPaymentStatus = 'partial';
        } else {
          newPaymentStatus = 'pending';
        }

        await jobRef.update({
          'paymentRecords': paymentRecords,
          'amountPaid': newAmountPaid,
          'remainingAmount': newRemainingAmount,
          'paymentStatus': newPaymentStatus,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        AppSnackbar().show(
          title: "Success",
          message: "Payment verified successfully!",
          type: SnackType.success,
        );
      } else {
        if (rejectionReason == null || rejectionReason.trim().isEmpty) {
          AppSnackbar().show(
            title: "Required",
            message: "Rejection reason is required",
            type: SnackType.warning,
          );
          return;
        }

        paymentRecords[recordIndex] = {
          ...paymentRecords[recordIndex],
          'status': 'rejected',
          'rejectedAt': Timestamp.now(),
          'rejectedBy': uid,
          'rejectionReason': rejectionReason.trim(),
        };

        await jobRef.update({
          'paymentRecords': paymentRecords,
          'paymentStatus': 'pending',
          'updatedAt': FieldValue.serverTimestamp(),
        });

        AppSnackbar().show(
          title: "Success",
          message: "Payment rejected",
          type: SnackType.success,
        );
      }
    } catch (e) {
      debugPrint('Error verifying payment: $e');
      AppSnackbar().show(
        title: "Error",
        message: "Failed to update payment: $e",
        type: SnackType.error,
      );
    }
  }
}
