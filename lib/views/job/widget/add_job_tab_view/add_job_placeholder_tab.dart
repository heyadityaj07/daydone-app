import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/views/job/widget/dialogs/copy_quote_items_dialog.dart';
import 'package:day_done/model/task_model.dart';

class AddJobPlaceholderTab extends GetView<AddJobController> {
  final String tabName;
  const AddJobPlaceholderTab({super.key, required this.tabName});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    String title = "$tabName Unavailable";
    String subtitle = "$tabName becomes available once the Job is published.";
    String? btnText;

    if (tabName == 'To-Do') {
      title = "No todos yet";
      subtitle =
          "Create todos and assign them to team members to track progress.";
      btnText = "Create First Todo";
    } else if (tabName == 'Payment') {
      title = "Payments Unavailable";
      subtitle = "Create a quote to enable payment tracking and invoicing.";
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 20),
      child: DottedBorder(
        options: RoundedRectDottedBorderOptions(
          color: theme.MstrokeColor,
          strokeWidth: 1,
          dashPattern: const [6, 4],
          radius: const Radius.circular(12),
          padding: EdgeInsets.zero,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  tabName == 'To-Do'
                      ? Icons.check_circle_outline
                      : tabName == 'Payment'
                          ? Icons.credit_card_outlined
                          : Icons.description_outlined,
                  color: primary,
                  size: 32,
                ),
              ),
              16.height,
              Text(
                title,
                style: AppStyle.tx14W4001111.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.MprimaryText,
                ),
              ),
              8.height,
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: AppStyle.tx14W4001111.copyWith(
                  color: theme.MsecondaryText,
                ),
              ),
              if (btnText != null) ...[
                24.height,
                ElevatedButton(
                  onPressed: () => controller.addTodo(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                  child: Text(
                    btnText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (tabName == 'To-Do') ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(height: 1, width: 40, color: theme.MstrokeColor),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            "or",
                            style: TextStyle(
                              color: theme.MsecondaryText,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Container(height: 1, width: 40, color: theme.MstrokeColor),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      int lineItemsFound = controller.tasks.where((t) => t.name.trim().isNotEmpty).length;
                      int willBeCopied = lineItemsFound;
                      if (willBeCopied > 0) {
                        showCopyQuoteItemsDialog(
                          context: context,
                          lineItemsFound: lineItemsFound,
                          willBeCopied: willBeCopied,
                          existingTodosCount: controller.todos.length,
                          onConfirm: (bool replace) {
                            if (replace) {
                              controller.todos.clear();
                            }
                            int copied = 0;
                            for (var t in controller.tasks) {
                              if (t.name.trim().isNotEmpty) {
                                controller.todos.add(
                                  TodoItem(
                                    text: t.description.isNotEmpty
                                        ? '${t.name} - ${t.description}'
                                        : t.name,
                                    completed: false,
                                    skipped: false,
                                  ),
                                );
                                copied++;
                              }
                            }
                            if (copied > 0) {
                              Get.snackbar(
                                'Success',
                                '$copied line item(s) copied to To-Dos',
                                snackPosition: SnackPosition.BOTTOM,
                                backgroundColor: Colors.green.withOpacity(0.1),
                                colorText: Colors.green,
                              );
                            }
                          },
                        );
                      } else {
                        Get.snackbar(
                          'No Items',
                          'There are no line items with a description in the quote.',
                          snackPosition: SnackPosition.BOTTOM,
                        );
                      }
                    },
                    icon: Icon(
                      Icons.content_copy,
                      size: 16,
                      color: primary,
                    ),
                    label: Text(
                      "Copy Quote Line Items",
                      style: TextStyle(
                        color: primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: primary.withOpacity(0.5)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      backgroundColor: primary.withOpacity(0.05),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
