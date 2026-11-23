import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/DebtController.dart';
import 'package:day_done/model/DebtModel.dart';
import 'package:day_done/model/InvoiceModel.dart';
import 'package:day_done/views/profile/debt/widgets/SendReminderDialog.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class InvoiceTile extends StatelessWidget {
  final InvoiceModel invoice;
  final DebtModel customer;

  const InvoiceTile({super.key, required this.invoice, required this.customer});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final bool isOverdue = invoice.dueIn.contains("overdue");
    final controller = Get.find<DebtController>();

    final bool isDueToday = invoice.dueIn.toLowerCase().contains("due today");

    Color badgeText = theme.warningText;
    Color badgeBg = theme.warningBg;

    if (isOverdue) {
      badgeText = theme.errorText;
      badgeBg = theme.errorBg;
    } else if (isDueToday) {
      badgeText = theme.successText;
      badgeBg = theme.successBg;
    }

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.MstrokeColor.withOpacity(0.3)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth > 500) {
            // Wide layout (iPad / Web)
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        invoice.title,
                        style: TextStyle(
                          color: theme.MprimaryText,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Job ID: ${invoice.jobId}",
                        style: TextStyle(
                          color: theme.MsecondaryText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        "Amount",
                        style: TextStyle(
                          color: theme.MsecondaryText,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        invoice.amount,
                        style: TextStyle(
                          color: theme.MprimaryText,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today,
                            size: 12,
                            color: theme.MsecondaryText,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "Due Date",
                            style: TextStyle(
                              color: theme.MsecondaryText,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        invoice.dueDate,
                        style: TextStyle(
                          color: theme.MprimaryText,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: badgeText.withOpacity(0.3)),
                  ),
                  child: Text(
                    invoice.dueIn,
                    style: TextStyle(
                      color: badgeText,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                _buildReminderButton(context, controller, theme),
              ],
            );
          }

          // Narrow layout (Mobile)
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          invoice.title,
                          style: TextStyle(
                            color: theme.MprimaryText,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Job ID: ${invoice.jobId}",
                          style: TextStyle(
                            color: theme.MsecondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: badgeText.withOpacity(0.3)),
                    ),
                    child: Text(
                      invoice.dueIn,
                      style: TextStyle(
                        color: badgeText,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today,
                            size: 12,
                            color: theme.MsecondaryText,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "Due Date",
                            style: TextStyle(
                              color: theme.MsecondaryText,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        invoice.dueDate,
                        style: TextStyle(
                          color: theme.MprimaryText,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        "Amount",
                        style: TextStyle(
                          color: theme.MsecondaryText,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        invoice.amount,
                        style: TextStyle(
                          color: theme.MprimaryText,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: _buildReminderButton(context, controller, theme),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildReminderButton(
    BuildContext context,
    DebtController controller,
    ThemeConfig theme,
  ) {
    return Obx(() {
      final methods = controller.getReminderMethods(customer);
      final bool canSendAny = methods['email']! || methods['sms']!;
      final lastSent = invoice.lastReminderSent;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (lastSent != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                "Last sent: ${DateFormat('d MMM').format(lastSent)}",
                style: outfitMedium(fontSize: 10, color: theme.warningText),
              ),
            ),
          GestureDetector(
            onTap: () {
              Get.dialog(
                SendReminderDialog(invoice: invoice, customer: customer),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: canSendAny
                    ? primary.withOpacity(0.05)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: canSendAny ? primary : theme.MstrokeColor,
                  width: 1,
                ),
              ),
              child: Text(
                "Send Reminder",
                style: outfitMedium(
                  fontSize: 12,
                  color: canSendAny ? primary : theme.MsecondaryText,
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}
