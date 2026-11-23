import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/employees_side/employee_notification_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../configure/color.dart';

class EmployeeNotificationScreen
    extends GetView<EmployeeNotificationController> {
  const EmployeeNotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<EmployeeNotificationController>()) {
      Get.put(EmployeeNotificationController());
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
                    final hasNotifications =
                        controller.notifications.isNotEmpty;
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
                          Tooltip(
                            message: "Delete all notifications",
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: isDeletingAll
                                  ? null
                                  : () => controller.deleteAllNotifications(),
                              child: Container(
                                padding: const EdgeInsets.all(4),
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
                                        size: 24,
                                      ),
                              ),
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
                      _chip(
                        "All (${controller.notifications.length})",
                        'all',
                        context,
                      ),
                      _chip(
                        "Unread (${controller.unreadCount})",
                        'unread',
                        context,
                      ),
                      _chip(
                        "Read (${controller.notifications.length - controller.unreadCount})",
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
    final createdAtMillis = notification['createdAtMillis'] ?? 0;
    final id = notification['id'];

    return Dismissible(
      key: Key(id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 15),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        return await controller.confirmAndDeleteNotification(id);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        decoration: BoxDecoration(
          color: isRead
              ? theme.McardBackground
              : colorPrimary.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isRead ? theme.MstrokeColor : colorPrimary.withOpacity(0.3),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: () => controller.handleNotificationClick(notification),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                children: [
                  Row(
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
                              notification['body'] ??
                                  notification['message'] ??
                                  '',
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.MsecondaryText,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _formatTimeAgo(createdAtMillis),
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
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (!isRead)
                        TextButton(
                          onPressed: () => controller.markAsRead(id),
                          child: const Text(
                            "Mark as read",
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      TextButton(
                        onPressed: () => controller.deleteNotification(id),
                        child: const Text(
                          "Delete",
                          style: TextStyle(fontSize: 12, color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  IconData _getIcon(String type) {
    switch (type) {
      case 'holiday_request':
        return Icons.calendar_today_outlined;
      case 'job_assigned':
        return Icons.assignment_ind_outlined;
      case 'job_updated':
        return Icons.edit_outlined;
      case 'job_completed':
        return Icons.check_circle_outline;
      default:
        return Icons.notifications;
    }
  }

  Color _getIconColor(String type) {
    switch (type) {
      case 'holiday_request':
        return Colors.green;
      case 'job_assigned':
      case 'job_updated':
        return Colors.blue;
      case 'job_completed':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _formatTimeAgo(int timestamp) {
    if (timestamp == 0) return '';
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final diff = DateTime.now().difference(date);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';

    return "${date.day}/${date.month}/${date.year}";
  }
}
