import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ManageLineItemsDialog extends StatelessWidget {
  final JobDetailsController controller;

  const ManageLineItemsDialog({Key? key, required this.controller}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    
    return Dialog(
      backgroundColor: theme.McardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 600,
        height: 600,
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Manage Line Items",
                  style: AppStyle.tx16W500White.copyWith(
                    fontSize: 18,
                    color: theme.MprimaryText,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () => Get.back(),
                  icon: Icon(Icons.close, color: theme.MprimaryText),
                ),
              ],
            ),
            16.height,
            Expanded(
              child: Obx(() {
                final tasks = controller.jobTasks;
                if (tasks.isEmpty) {
                  return Center(
                    child: Text(
                      "No line items added yet.",
                      style: TextStyle(color: theme.MsecondaryText),
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    final item = tasks[index];
                    return Card(
                      color: theme.MprimaryBackground,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(color: theme.MstrokeColor),
                      ),
                      child: ListTile(
                        title: Text(
                          item['name'] ?? 'Unnamed Item',
                          style: TextStyle(color: theme.MprimaryText, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          "Qty: ${item['quantity'] ?? 1}  •  £${item['price'] ?? '0.00'}",
                          style: TextStyle(color: theme.MsecondaryText),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () {
                            // Delete logic
                            final updatedTasks = List<Map<String, dynamic>>.from(tasks);
                            updatedTasks.removeAt(index);
                            controller.db.collection('jobs').doc(controller.jobId.value).update({
                              'tasks': updatedTasks,
                            });
                            controller.jobTasks.value = updatedTasks;
                          },
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
            16.height,
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  // Simply navigate to the existing edit screen for adding items
                  Get.back();
                  Get.toNamed(Routes.editJob, arguments: controller.jobId.value);
                },
                icon: const Icon(Icons.edit, size: 18),
                label: const Text("Open Edit Job Editor"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
