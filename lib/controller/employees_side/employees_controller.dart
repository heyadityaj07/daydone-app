import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/configure/api_config.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/model/employee_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class EmployeesController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── State ──────────────────────────────────────────────────────────────────
  var employees = <Employee>[].obs; // accepted employees (from 'users')
  var pendingInvites = <Employee>[].obs; // pending invites (from 'invites')
  var jobCounts = <String, int>{}.obs; // empId → job count
  var taskStats =
      <String, Map<String, int>>{}.obs; // empId → {total, active, completed}
  var approvedHolidays = <Map<String, dynamic>>[].obs; // approved holiday docs

  var filteredEmployees = <Employee>[].obs; // current display list
  var selectedFilter = 'All'.obs; // All / Accepted / Pending
  var isLoading = true.obs;

  // ─── Text controllers ────────────────────────────────────────────────────────
  final TextEditingController searchController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController(
    text: '+44',
  );
  final TextEditingController holidayAllowanceController =
      TextEditingController();
  var canViewCustomers = false.obs;
  var canBeAssigned = true.obs;
  var selectedRole = 'employee'.obs; // 'employee' or 'manager'

  // ─── Tenant limit ────────────────────────────────────────────────────────────
  var employeeLimit = 0.obs;

  StreamSubscription? _empSub;
  StreamSubscription? _inviteSub;
  StreamSubscription? _jobsSub;
  StreamSubscription? _holidaySub;

  // ─── Lifecycle ───────────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    _loadTenantLimit();
    _startEmployeesListener();
    _startInvitesListener();
    _startJobsListener();
    _startHolidaysListener();
    searchController.addListener(_applyFilter);
  }

  void clearForm() {
    nameController.clear();
    emailController.clear();
    phoneController.text = '+44';
    holidayAllowanceController.text = '25';
    canViewCustomers.value = false;
    canBeAssigned.value = true;
    selectedRole.value = 'employee';
  }

  @override
  void onClose() {
    searchController.dispose();
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    holidayAllowanceController.dispose();
    _empSub?.cancel();
    _inviteSub?.cancel();
    _jobsSub?.cancel();
    _holidaySub?.cancel();
    super.onClose();
  }

  // ─── Tenant limit ────────────────────────────────────────────────────────────
  Future<void> _loadTenantLimit() async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;
    try {
      final doc = await _db.collection('tenants').doc(tenantId).get();
      employeeLimit.value = ((doc.data()?['employeeLimit'] as num?) ?? 5)
          .toInt();
    } catch (_) {}
  }

  bool get canAddMore => employeeLimit.value == 0
      ? false
      : (employees.length + pendingInvites.length) < employeeLimit.value;

  // ─── Listeners ───────────────────────────────────────────────────────────────

  void _startEmployeesListener() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    isLoading.value = true;
    _empSub = _db
        .collection('users')
        .where('tenantId', isEqualTo: tenantId)
        .where('role', whereIn: ['employee', 'manager'])
        .snapshots()
        .listen((snap) {
          employees.value =
              snap.docs.map((d) => Employee.fromFirestore(d)).toList()
                ..sort(_byDate);
          _applyJobCounts();
          isLoading.value = false;
        }, onError: (_) => isLoading.value = false);
  }

  void _startInvitesListener() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    _inviteSub = _db
        .collection('invites')
        .where('tenantId', isEqualTo: tenantId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .listen((snap) {
          pendingInvites.value =
              snap.docs.map((d) => Employee.fromInvite(d)).toList()
                ..sort(_byDate);
          _applyFilter();
        });
  }

  void _startJobsListener() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    _jobsSub = _db
        .collection('jobs')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen((snap) {
          final counts = <String, int>{};
          final stats = <String, Map<String, int>>{};

          for (final doc in snap.docs) {
            final data = doc.data();
            final assigned =
                (data['assignedEmployees'] as List<dynamic>?) ?? [];

            // Get tasks from employeeTasks or tasks field
            final rawTasks =
                (data['employeeTasks'] as List<dynamic>?) ??
                (data['tasks'] as List<dynamic>?) ??
                [];

            // Only process if tasks are maps (not just IDs)
            final taskList = rawTasks
                .whereType<Map<String, dynamic>>()
                .toList();

            for (final empId in assigned) {
              final id = empId.toString();
              counts[id] = (counts[id] ?? 0) + 1;

              // Aggregate task stats
              if (!stats.containsKey(id)) {
                stats[id] = {'total': 0, 'active': 0, 'completed': 0};
              }

              for (final task in taskList) {
                stats[id]!['total'] = stats[id]!['total']! + 1;
                final isCompleted =
                    task['completed'] == true || task['status'] == 'completed';
                if (isCompleted) {
                  stats[id]!['completed'] = stats[id]!['completed']! + 1;
                } else {
                  stats[id]!['active'] = stats[id]!['active']! + 1;
                }
              }
            }
          }
          jobCounts.value = counts;
          taskStats.value = stats;
          _applyJobCounts();
        });
  }

  void _startHolidaysListener() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    _holidaySub = _db
        .collection('holidayRequests')
        .where('tenantId', isEqualTo: tenantId)
        .where('status', isEqualTo: 'approved')
        .snapshots()
        .listen((snap) {
          approvedHolidays.value = snap.docs.map((d) {
            final data = d.data();
            return {
              'id': d.id,
              ...data,
              'startDate': (data['startDate'] as Timestamp?)?.toDate(),
              'endDate': (data['endDate'] as Timestamp?)?.toDate(),
            };
          }).toList();
        });
  }

  int calculateUsedHolidays(String employeeId) {
    int used = 0;
    final int currentYear = DateTime.now().year;

    final employeeHolidays = approvedHolidays.where(
      (h) => h['employeeId'] == employeeId,
    );

    for (var h in employeeHolidays) {
      final startDate = h['startDate'] as DateTime?;
      if (startDate != null && startDate.year == currentYear) {
        if (h['totalDays'] != null) {
          used += (h['totalDays'] as num).toInt();
        } else {
          final endDate = h['endDate'] as DateTime?;
          if (endDate != null) {
            final diff = endDate.difference(startDate).inDays;
            used += (diff + 1).abs();
          } else {
            used += 1;
          }
        }
      }
    }
    return used;
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────────

  int _byDate(Employee a, Employee b) {
    final dateA = a.createdAt ?? DateTime(2000);
    final dateB = b.createdAt ?? DateTime(2000);
    return dateB.compareTo(dateA);
  }

  void _applyJobCounts() {
    final withCounts = employees
        .map((e) => e.copyWith(jobsAssigned: jobCounts[e.id] ?? 0))
        .toList();
    employees.value = withCounts;
    _applyFilter();
  }

  void _applyFilter() {
    final q = searchController.text.toLowerCase();
    final all = [...employees, ...pendingInvites];

    filteredEmployees.value = all.where((emp) {
      final matchSearch =
          emp.fullName.toLowerCase().contains(q) ||
          emp.email.toLowerCase().contains(q);
      final matchTab =
          selectedFilter.value == 'All' ||
          (selectedFilter.value == 'Accepted' && !emp.isPending) ||
          (selectedFilter.value == 'Pending' && emp.isPending);
      return matchSearch && matchTab;
    }).toList()..sort(_byDate);
  }

  void setFilter(String filter) {
    selectedFilter.value = filter;
    _applyFilter();
  }

  // ─── Upcoming holiday check ──────────────────────────────────────────────────

  Map<String, dynamic>? getUpcomingHoliday(String employeeId) {
    final today = DateTime.now();
    final todayMidnight = DateTime(today.year, today.month, today.day);
    try {
      return approvedHolidays.firstWhere((h) {
        if (h['employeeId'] != employeeId) return false;
        final start = h['startDate'] as DateTime?;
        if (start == null) return false;

        // Normalize with 12h shift
        final sShifted = start.add(const Duration(hours: 12));
        final startMidnight = DateTime(
          sShifted.year,
          sShifted.month,
          sShifted.day,
        );

        return startMidnight.isAtSameMomentAs(todayMidnight) ||
            startMidnight.isAfter(todayMidnight);
      });
    } catch (_) {
      return null;
    }
  }

  // ─── CRUD ────────────────────────────────────────────────────────────────────

  Future<void> inviteEmployee({
    required String name,
    required String email,
    required String phoneNumber,
    required int holidayAllowance,
    required String role,
  }) async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      _showError('Session expired. Please login again.');
      return;
    }
    if (!canAddMore) {
      _showError(
        'Employee limit reached (${employeeLimit.value}). Please upgrade.',
      );
      return;
    }

    if (role == 'manager') {
      final existingManager = employees.firstWhereOrNull(
        (e) => e.role == 'manager',
      );
      if (existingManager != null) {
        _showError(
          'Only one manager is allowed. Please demote the current manager first.',
        );
        return;
      }
      final pendingManager = pendingInvites.firstWhereOrNull(
        (e) => e.role == 'manager',
      );
      if (pendingManager != null) {
        _showError('An invite for a manager is already pending.');
        return;
      }
    }

    isLoading.value = true;
    try {
      final emailNorm = email.trim().toLowerCase();

      // Already a member?
      final existing = await _db
          .collection('users')
          .where('tenantId', isEqualTo: tenantId)
          .where('email', isEqualTo: emailNorm)
          .get();
      if (existing.docs.isNotEmpty) {
        _showError('This email is already in this workspace.');
        return;
      }

      // Already invited?
      final pending = await _db
          .collection('invites')
          .where('tenantId', isEqualTo: tenantId)
          .where('email', isEqualTo: emailNorm)
          .where('status', isEqualTo: 'pending')
          .get();
      if (pending.docs.isNotEmpty) {
        _showError('An invitation is already pending for this email.');
        return;
      }

      // Get business name for email
      final tenantDoc = await _db.collection('tenants').doc(tenantId).get();
      final businessName = tenantDoc.data()?['businessName'] ?? 'Our Company';
      final token = _generateToken(32);

      final authUid = FirebaseAuth.instance.currentUser?.uid;
      debugPrint('=== DEBUG INVITE FLOW ===');
      debugPrint('Auth UID: $authUid');
      debugPrint('Tenant ID: $tenantId');
      debugPrint('Role: $role');

      final invitePayload = {
        'token': token,
        'tenantId': tenantId,
        'role': role,
        'name': name,
        'email': emailNorm,
        'phoneNumber': phoneNumber,
        'holidayAllowance': holidayAllowance,
        'status': 'pending',
        'createdBy': FirebaseAuth.instance.currentUser?.uid ?? "",
        'createdAt': FieldValue.serverTimestamp(),
      };

      debugPrint(
        'Attempting to create /invites document with payload: $invitePayload',
      );
      debugPrint('Operation: Single write (DocumentReference.add)');

      // Create invite
      await _db.collection('invites').add(invitePayload);

      debugPrint('Successfully created /invites document');
      debugPrint('Attempting to increment tenant employeeCount');

      // Update tenant count
      await _db.collection('tenants').doc(tenantId).update({
        'employeeCount': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      debugPrint('Successfully incremented tenant employeeCount');

      // Send invite email via API
      final inviteUrl = '${ApiConfig.webUrl}accept-invite?token=$token';

      final result = await FirebaseFunctions.instance
          .httpsCallable('sendInviteEmail')
          .call({
            'name': name,
            'email': emailNorm,
            'inviteUrl': inviteUrl,
            'businessName': businessName,
          });

      if (result.data != null && result.data['success'] == true) {
        _clearForm();
        _showSuccess('Invitation sent to $emailNorm.');
        if (Get.context != null) {
          Navigator.of(Get.context!).pop();
        }
      } else {
        _showError(
          'Failed to send invitation: ${result.data?['message'] ?? 'Unknown error'}',
        );
      }
    } catch (e) {
      _showError('Failed to send invitation: $e');
      debugPrint(e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> editEmployee(
    Employee employee, {
    required String fullName,
    required String phoneNumber,
    required bool customerAccess,
    required bool assignable,
    required int holidayAllowance,
    required String role,
  }) async {
    try {
      if (role != employee.role) {}

      await _db.collection('users').doc(employee.id).update({
        'fullName': fullName,
        'phoneNumber': phoneNumber,
        'customerAccess': customerAccess,
        'holidayAllowance': holidayAllowance,
        'role': role,
        'assignable': assignable,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _showSuccess('Employee updated successfully.');
      if (Get.context != null) {
        Navigator.of(Get.context!).pop();
      }
    } catch (e) {
      _showError('Failed to update employee: $e');
    }
  }

  Future<void> toggleRole(Employee employee) async {
    try {
      final newRole = employee.role == 'manager' ? 'employee' : 'manager';
      debugPrint(
        "DEBUG [EmployeesController]: Toggling role for ${employee.fullName} to $newRole",
      );
      final tenantId = AppPreferences.getTenantId() ?? employee.tenantId ?? '';

      // --- Confirmation Dialog ---
      String title = '';
      String message = '';
      String confirmText = '';
      Color confirmColor = const Color(0xFF2563EB); // Blue

      final existingManager = employees.firstWhereOrNull(
        (e) => e.role == 'manager' && e.id != employee.id,
      );

      if (newRole == 'manager') {
        title = 'Make manager?';
        if (existingManager != null) {
          message =
              'Make ${employee.fullName} the Manager? The current Manager will become an Employee.';
        } else {
          message =
              'Make ${employee.fullName} the Manager? They will gain Manager workspace access.';
        }
        confirmText = 'Make manager';
        confirmColor = const Color(0xFF4F46E5); // Indigo
      } else {
        title = 'Demote to Employee?';
        message =
            'Are you sure you want to demote ${employee.fullName} to an Employee?';
        confirmText = 'Demote';
        confirmColor = const Color(0xFFDC2626); // Red
      }

      final confirm = await _showConfirmDialog(
        title,
        message,
        confirmText,
        confirmButtonColor: confirmColor,
      );
      if (!confirm) return;
      // -------------------------

      debugPrint(
        "DEBUG [EmployeesController]: Updating users collection for ${employee.id} with newRole: $newRole",
      );
      await _db.collection('users').doc(employee.id).update({
        'role': newRole,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (newRole == 'manager' && existingManager != null) {
        debugPrint(
          "DEBUG [EmployeesController]: Demoting existing manager ${existingManager.fullName} to employee",
        );
        await _db.collection('users').doc(existingManager.id).update({
          'role': 'employee',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      try {
        if (newRole == 'manager') {
          debugPrint(
            "DEBUG [EmployeesController]: Promoting ${employee.fullName} to manager in tenant $tenantId",
          );
          if (tenantId.isNotEmpty) {
            await _db.collection('tenants').doc(tenantId).update({
              'managerId':
                  employee.id, // Also try managerId instead of managerUid
              'managerUid': employee.id,
              'updatedAt': FieldValue.serverTimestamp(),
            });

            // Add notification for promotion
            String bodyText = '${employee.fullName} is now the Manager.';
            if (existingManager != null) {
              bodyText += ' ${existingManager.fullName} is now an Employee.';
            }

            final notification = {
              'id': 'notif_${DateTime.now().millisecondsSinceEpoch}',
              'title': 'Manager changed',
              'message': bodyText,
              'type': 'employee_joined',
              'createdAtMillis': DateTime.now().millisecondsSinceEpoch,
              'createdAt': DateTime.now().millisecondsSinceEpoch,
              'isRead': false,
              'metadata': existingManager != null
                  ? {
                      'employeeId': employee.id,
                      'previousManagerId': existingManager.id,
                      'roleChange': 'manager_swap',
                    }
                  : {
                      'employeeId': employee.id,
                      'roleChange': 'manager_promotion',
                    },
            };

            await _db.collection('notifications').doc(tenantId).set({
              'notifications': FieldValue.arrayUnion([notification]),
            }, SetOptions(merge: true));

            // Add employee_notification for the new manager
            await _db.collection('employee_notifications').add({
              'userId': employee.id,
              'tenantId': tenantId,
              'type': 'manager_role_changed',
              'roleChange': existingManager != null
                  ? 'manager_swap'
                  : 'manager_promotion',
              'title': 'You are now the Manager',
              'body': 'You now have Manager access to this workspace.',
              'isRead': false,
              'createdAt': FieldValue.serverTimestamp(),
            });

            if (existingManager != null) {
              // Add employee_notification for the demoted manager
              await _db.collection('employee_notifications').add({
                'userId': existingManager.id,
                'tenantId': tenantId,
                'type': 'manager_role_changed',
                'roleChange': 'manager_swap',
                'title': 'You are now an Employee',
                'body': 'Your Manager access has been removed.',
                'isRead': false,
                'createdAt': FieldValue.serverTimestamp(),
              });
            }
          }
        } else {
          debugPrint(
            "DEBUG [EmployeesController]: Demoting ${employee.fullName} to employee in tenant $tenantId",
          );
          if (tenantId.isNotEmpty) {
            await _db.collection('tenants').doc(tenantId).update({
              'managerId': null,
              'managerUid': null,
              'updatedAt': FieldValue.serverTimestamp(),
            });

            // Add notification for demotion
            final notification = {
              'id': 'notif_${DateTime.now().millisecondsSinceEpoch}',
              'title': 'Manager changed',
              'message': '${employee.fullName} is now an Employee.',
              'type': 'employee_joined',
              'createdAtMillis': DateTime.now().millisecondsSinceEpoch,
              'createdAt': DateTime.now().millisecondsSinceEpoch,
              'isRead': false,
              'metadata': {
                'employeeId': employee.id,
                'roleChange': 'manager_demotion',
              },
            };

            await _db.collection('notifications').doc(tenantId).set({
              'notifications': FieldValue.arrayUnion([notification]),
            }, SetOptions(merge: true));

            // Add employee_notification for demotion
            await _db.collection('employee_notifications').add({
              'userId': employee.id,
              'tenantId': tenantId,
              'type': 'manager_role_changed',
              'roleChange': 'manager_demotion',
              'title': 'You are now an Employee',
              'body': 'Your Manager access has been removed.',
              'isRead': false,
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
        }
      } catch (e) {
        debugPrint("DEBUG [EmployeesController]: Ignored tenant update error: $e");
      }

      _showSuccess(
        newRole == 'manager'
            ? 'Manager updated'
            : '${employee.fullName} is now an Employee.',
      );
    } catch (e) {
      _showError('Failed to change role: $e');
    }
  }

  Future<void> deleteEmployee(Employee employee) async {
    final tenantId = AppPreferences.getTenantId() ?? employee.tenantId ?? '';
    try {
      if (employee.isPending) {
        // Cancel the invite
        await _db.collection('invites').doc(employee.id).delete();
        await _db.collection('tenants').doc(tenantId).update({
          'employeeCount': FieldValue.increment(-1),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        Get.back();
        _showSuccess('Invitation cancelled.');
      } else {
        // Archive to pastEmployees
        await _archiveToPastEmployees(employee);

        // Delete any associated invite
        try {
          final inviteSnap = await _db
              .collection('invites')
              .where('email', isEqualTo: employee.email)
              .where('tenantId', isEqualTo: tenantId)
              .get();
          for (final d in inviteSnap.docs) {
            await d.reference.delete();
          }
        } catch (_) {}

        // Delete user doc
        await _db.collection('users').doc(employee.id).delete();

        // Update tenant count and managerUid if applicable
        final tenantUpdates = <String, dynamic>{
          'employeeCount': FieldValue.increment(-1),
          'updatedAt': FieldValue.serverTimestamp(),
        };
        if (employee.role == 'manager') {
          tenantUpdates['managerUid'] = null;
        }

        await _db.collection('tenants').doc(tenantId).update(tenantUpdates);
        Get.back();
        _showSuccess('${employee.fullName} removed and archived.');
      }
    } catch (e) {
      _showError('Failed to remove employee: $e');
    }
  }

  Future<void> resendInvite(Employee employee) async {
    try {
      final tenantId = AppPreferences.getTenantId() ?? '';
      final tenantDoc = await _db.collection('tenants').doc(tenantId).get();
      final businessName = tenantDoc.data()?['businessName'] ?? 'Our Company';
      // final token = _generateToken(32);

      // Update existing invite with new token
      await _db.collection('invites').doc(employee.id).update({
        'resentAt': FieldValue.serverTimestamp(),
      });

      final inviteRef = _db.collection('invites').doc(employee.id);
      final inviteSnap = await inviteRef.get();

      if (!inviteSnap.exists) {
        throw Exception('Invite not found');
      }

      final token = inviteSnap.data()?['token'];
      if (token == null || token.isEmpty) {
        throw Exception('Invite token missing');
      }

      final inviteUrl = '${ApiConfig.webUrl}accept-invite?token=$token';

      final result = await FirebaseFunctions.instance
          .httpsCallable('sendInviteEmail')
          .call({
            'name': employee.fullName,
            'email': employee.email,
            'inviteUrl': inviteUrl,
            'businessName': businessName,
          });

      if (result.data != null && result.data['success'] == true) {
        _showSuccess('Invite resent to ${employee.email}.');
      } else {
        _showError(
          'Failed to resend invite: ${result.data?['message'] ?? 'Unknown error'}',
        );
      }
    } catch (e) {
      _showError('Failed to resend invite: $e');
    }
  }

  // ─── Internals ───────────────────────────────────────────────────────────────

  Future<void> _archiveToPastEmployees(Employee employee) async {
    try {
      final uid = AppPreferences.getDisplayName() ?? '';
      await _db.collection('pastEmployees').add({
        'employeeId': employee.id,
        'tenantId': employee.tenantId,
        'fullName': employee.fullName,
        'email': employee.email,
        'phoneNumber': employee.phoneNumber,
        'role': employee.role,
        'customerAccess': employee.hasCustomerAccess,
        'holidayAllowance': employee.holidayAllowance,
        'jobsAssigned': jobCounts[employee.id] ?? 0,
        'joinedAt': employee.createdAt != null
            ? Timestamp.fromDate(employee.createdAt ?? DateTime.now())
            : null,
        'removedAt': FieldValue.serverTimestamp(),
        'removedByName': uid,
        'reason': 'deleted',
      });
    } catch (_) {
      // Don't block deletion if archiving fails
    }
  }

  String _generateToken(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rnd = Random.secure();
    return String.fromCharCodes(
      Iterable.generate(
        length,
        (_) => chars.codeUnitAt(rnd.nextInt(chars.length)),
      ),
    );
  }

  void _clearForm() {
    nameController.clear();
    emailController.clear();
    phoneController.text = '+44';
    holidayAllowanceController.clear();
    canViewCustomers.value = false;
    selectedRole.value = 'employee';
  }

  void _showSuccess(String message) => AppSnackbar().show(
    title: 'Success',
    message: message,
    position: SnackPosition.BOTTOM,
    type: SnackType.success,
  );

  void _showError(String message) => AppSnackbar().show(
    title: 'Error',
    message: message,
    position: SnackPosition.BOTTOM,
    type: SnackType.error,
  );

  Future<bool> _showConfirmDialog(
    String title,
    String contentText,
    String confirmText, {
    Color? confirmButtonColor,
  }) async {
    final context = Get.context;
    if (context == null) return false;
    final theme = ThemeConfig(context);

    bool? confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.McardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          title,
          style: outfitBold(fontSize: 18, color: theme.MprimaryText),
        ),
        content: Text(
          contentText,
          style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              "Cancel",
              style: outfitMedium(
                fontSize: 14,
                color: const Color(0xFF6B7280),
              ), // gray-500
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  confirmButtonColor ?? const Color(0xFFDC2626), // default red
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 0,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              confirmText,
              style: outfitMedium(fontSize: 14, color: Colors.white),
            ),
          ),
        ],
      ),
    );

    return confirm == true;
  }
}
