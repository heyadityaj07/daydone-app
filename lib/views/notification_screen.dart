import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/NotificationController.dart';
import 'package:day_done/model/payment_update.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../configure/color.dart';

class NotificationScreen extends GetView<NotificationController> {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<NotificationController>()) {
      Get.put(NotificationController());
    }
    final theme = ThemeConfig(context);
    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: Column(
          children: [
            /// ================= APP BAR =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: theme.McardBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: Icon(Icons.arrow_back, color: theme.MprimaryText),
                    ),
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        "Notifications",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Obx(() {
                    final hasNotifications = controller.notifications.isNotEmpty;
                    final isDeletingAll = controller.isDeletingAll.value;
                    final hasUnread = controller.unreadCount > 0;

                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Mark all as read
                        if (hasUnread)
                          GestureDetector(
                            onTap: () => controller.markAllAsRead(),
                            child: Icon(Icons.done_all, color: colorPrimary),
                          ),
                        if (hasUnread && hasNotifications)
                          const SizedBox(width: 12),
                        // Delete all
                        if (hasNotifications)
                          GestureDetector(
                            onTap: isDeletingAll
                                ? null
                                : () => controller.deleteAllNotifications(),
                            child: isDeletingAll
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.red.shade400,
                                    ),
                                  )
                                : Icon(
                                    Icons.delete_sweep_outlined,
                                    color: Colors.red.shade400,
                                  ),
                          ),
                        if (!hasUnread && !hasNotifications)
                          const SizedBox(width: 44),
                      ],
                    );
                  }),
                ],
              ),
            ),

            /// ================= FILTER CHIPS =================
            Obx(
              () => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _chip("All (${controller.allCount})", 'all', context),
                      _chip(
                        "Unread (${controller.unreadCountForRole})",
                        'unread',
                        context,
                      ),
                      _chip(
                        "Read (${controller.readCountForRole})",
                        'read',
                        context,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            /// ================= LIST =================
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                final items = controller.filteredNotifications;

                if (items.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.notifications_none,
                          size: 60,
                          color: theme.MsecondaryText,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "No notifications",
                          style: TextStyle(
                            color: theme.MprimaryText,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "You don't have any notifications yet",
                          style: TextStyle(
                            color: theme.MsecondaryText,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final notification = items[index];
                    return _notificationItem(
                      notification: notification,
                      context: context,
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  /// ================= FILTER CHIP =================
  Widget _chip(String text, String filterVal, BuildContext context) {
    final theme = ThemeConfig(context);
    final isSelected = controller.filter.value == filterVal;

    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: GestureDetector(
        onTap: () => controller.setFilter(filterVal),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? colorPrimary : theme.MsecondaryBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.MstrokeColor),
          ),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: isSelected ? Colors.white : theme.MsecondaryText,
            ),
          ),
        ),
      ),
    );
  }

  /// ================= NOTIFICATION ITEM =================
  Widget _notificationItem({
    required Map<String, dynamic> notification,
    required BuildContext context,
  }) {
    final theme = ThemeConfig(context);
    final isRead = notification['isRead'] ?? false;
    final type = notification['type'] ?? '';
    final createdAt = notification['createdAt'] ?? 0;
    final isClickable = controller.isClickable(notification);

    final isPaymentVerification = type == 'payment_verification_required';

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isPaymentVerification
            ? Colors.amber.withOpacity(0.05)
            : (isRead ? theme.McardBackground : Colors.blue.withOpacity(0.05)),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPaymentVerification
              ? Colors.amber.withOpacity(0.3)
              : (isRead ? theme.MstrokeColor : colorPrimary.withOpacity(0.3)),
        ),
      ),
      child: Column(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => controller.handleNotificationClick(notification),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// ICON
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _getIconColor(type).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _getIcon(type),
                    color: _getIconColor(type),
                    size: 20,
                  ),
                ),

                const SizedBox(width: 15),

                /// TEXTS
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification['title'] ?? '',
                        style: TextStyle(
                          fontWeight: isRead
                              ? FontWeight.w500
                              : FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        notification['message'] ?? notification['body'] ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.MsecondaryText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _formatTimeAgo(createdAt),
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ],
                  ),
                ),

                if (!isRead)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (!isRead)
                TextButton(
                  onPressed: () => controller.markAsRead(notification),
                  child: const Text(
                    "Mark as read",
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              TextButton(
                onPressed: () => controller.deleteNotification(notification),
                child: const Text(
                  "Delete",
                  style: TextStyle(fontSize: 12, color: Colors.red),
                ),
              ),
              if (type == 'payment_verification_required')
                _VerifyPaymentAction(
                  key: ValueKey(notification['id']),
                  metadata: Map<String, dynamic>.from(
                    notification['metadata'] ?? {},
                  ),
                  onVerify: () =>
                      _showPaymentVerificationDialog(context, notification),
                ),
            ],
          ),
        ],
      ),
    );
  }

  IconData _getIcon(String type) {
    switch (type) {
      case 'job_assigned':
        return Icons.assignment_ind_outlined;
      case 'job_updated':
        return Icons.edit_outlined;
      case 'job_created':
        return Icons.add;
      case 'job_completed':
      case 'job_paid':
      case 'payment_verified':
        return Icons.check_circle_outline;
      case 'job_started':
        return Icons.play_arrow_outlined;
      case 'job_cancelled':
      case 'payment_rejected':
        return Icons.cancel_outlined;
      case 'job_overdue':
        return Icons.access_time;
      case 'payment_received':
        return Icons.currency_pound;
      case 'payment_verification_required':
        return Icons.warning_amber_rounded;
      case 'task_completed':
        return Icons.check_box_outlined;
      case 'task_overdue':
        return Icons.error_outline;
      case 'employee_joined':
      case 'role_update':
      case 'manager_role_changed':
        return Icons.person_add_outlined;
      case 'customer_added':
        return Icons.groups_outlined;
      case 'quotation_accepted':
        return Icons.thumb_up_outlined;
      case 'quotation_rejected':
        return Icons.thumb_down_outlined;
      case 'quotation_viewed':
      case 'invoice_viewed':
        return Icons.visibility_outlined;
      case 'new_enquiry':
        return Icons.message_outlined;
      case 'holiday_approved':
      case 'holiday_rejected':
        return Icons.calendar_today_outlined;
      default:
        return Icons.notifications;
    }
  }

  Color _getIconColor(String type) {
    switch (type) {
      case 'job_assigned':
      case 'job_updated':
        return Colors.indigo;
      case 'job_created':
      case 'customer_added':
      case 'invoice_viewed':
        return Colors.blue;
      case 'job_completed':
      case 'job_paid':
      case 'payment_verified':
      case 'task_completed':
      case 'quotation_accepted':
      case 'employee_joined':
      case 'role_update':
      case 'manager_role_changed':
        return Colors.green;
      case 'job_started':
        return Colors.indigo;
      case 'job_cancelled':
        return Colors.grey;
      case 'job_overdue':
        return Colors.orange;
      case 'payment_verification_required':
      case 'payment_received':
        return Colors.amber;
      case 'payment_rejected':
      case 'task_overdue':
      case 'quotation_rejected':
        return Colors.red;
      case 'new_enquiry':
      case 'quotation_viewed':
        return Colors.purple;
      case 'holiday_approved':
        return Colors.green;
      case 'holiday_rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatTimeAgo(dynamic rawTimestamp) {
    if (rawTimestamp == null) return '';
    int millis = 0;
    if (rawTimestamp is int) {
      millis = rawTimestamp;
    } else if (rawTimestamp is Timestamp) {
      millis = rawTimestamp.millisecondsSinceEpoch;
    } else if (rawTimestamp is DateTime) {
      millis = rawTimestamp.millisecondsSinceEpoch;
    } else if (rawTimestamp is String) {
      millis = int.tryParse(rawTimestamp) ?? 0;
    }

    if (millis == 0) return '';
    final date = DateTime.fromMillisecondsSinceEpoch(millis);
    final diff = DateTime.now().difference(date);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';

    return "${date.day}/${date.month}/${date.year}";
  }

  void _showPaymentVerificationDialog(
    BuildContext context,
    Map<String, dynamic> notification,
  ) {
    final metadata = Map<String, dynamic>.from(notification['metadata'] ?? {});
    final jobId = metadata['jobId'];
    final amount = (metadata['amount'] ?? 0).toDouble();
    final paymentMethod = metadata['paymentMethod'] ?? 'bank_transfer';
    final paymentRecordId = metadata['paymentRecordId']?.toString();
    final paymentRecordIndex = (metadata['paymentRecordIndex'] as num?)
        ?.toInt();
    final customerName = metadata['customerName'] ?? 'Unknown';

    final rejectionReasonController = TextEditingController();

    Get.dialog(
      AlertDialog(
        title: const Text("Verify Payment"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Customer: $customerName"),
            const SizedBox(height: 5),
            Text("Amount: £${amount.toStringAsFixed(2)}"),
            const SizedBox(height: 5),
            Text("Method: ${paymentMethod.toString().replaceAll('_', ' ')}"),
            const SizedBox(height: 15),
            const Text("Has the customer completed this payment?"),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              Get.dialog(
                AlertDialog(
                  title: const Text("Reject Payment"),
                  content: TextField(
                    controller: rejectionReasonController,
                    decoration: const InputDecoration(
                      hintText: "Reason for rejection",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(),
                      child: const Text("Cancel"),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                      onPressed: () async {
                        if (rejectionReasonController.text.trim().isEmpty)
                          return;
                        Get.back(); // close reason dialog
                        Get.back(); // close verify dialog
                        await controller.handleVerifyPayment(
                          jobId: jobId,
                          paymentRecordId: paymentRecordId,
                          paymentRecordIndex: paymentRecordIndex,
                          approve: false,
                          amount: amount,
                          rejectionReason: rejectionReasonController.text,
                        );
                      },
                      child: const Text(
                        "Reject",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              );
            },
            child: const Text("Reject", style: TextStyle(color: Colors.red)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () async {
              Get.back();
              await controller.handleVerifyPayment(
                jobId: jobId,
                paymentRecordId: paymentRecordId,
                paymentRecordIndex: paymentRecordIndex,
                approve: true,
                amount: amount,
              );
            },
            child: const Text("Approve", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

/// "Verify" while the payment is still waiting for a decision, then the
/// decision itself. Follows the job, so it updates wherever the payment was
/// handled.
class _VerifyPaymentAction extends StatefulWidget {
  final Map<String, dynamic> metadata;
  final VoidCallback onVerify;

  const _VerifyPaymentAction({
    super.key,
    required this.metadata,
    required this.onVerify,
  });

  @override
  State<_VerifyPaymentAction> createState() => _VerifyPaymentActionState();
}

class _VerifyPaymentActionState extends State<_VerifyPaymentAction> {
  Stream<DocumentSnapshot<Map<String, dynamic>>>? _job;

  @override
  void initState() {
    super.initState();
    final jobId = widget.metadata['jobId']?.toString() ?? '';
    if (jobId.isNotEmpty) {
      _job = FirebaseFirestore.instance
          .collection('jobs')
          .doc(jobId)
          .snapshots();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _job,
      builder: (context, snapshot) {
        final records = snapshot.data?.data()?['paymentRecords'];
        final status = records is List
            ? notifiedPaymentStatus(
                records,
                paymentRecordId: widget.metadata['paymentRecordId']
                    ?.toString(),
                paymentRecordIndex:
                    (widget.metadata['paymentRecordIndex'] as num?)?.toInt(),
                amount: widget.metadata['amount'] as num? ?? 0,
              )
            : null;

        if (status == 'pending_verification') {
          return ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber,
              foregroundColor: Colors.black,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              minimumSize: const Size(0, 30),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: widget.onVerify,
            child: const Text(
              "Verify",
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          );
        }

        if (status != 'verified' && status != 'rejected') {
          return const SizedBox.shrink();
        }
        final verified = status == 'verified';
        final color = verified ? Colors.green : Colors.red;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                verified ? Icons.check_circle : Icons.cancel,
                size: 16,
                color: color,
              ),
              const SizedBox(width: 4),
              Text(
                verified ? "Verified" : "Rejected",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
