import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/DebtController.dart';
import 'package:day_done/model/DebtModel.dart';
import 'package:day_done/model/InvoiceModel.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class SendReminderDialog extends StatelessWidget {
  final InvoiceModel invoice;
  final DebtModel customer;

  const SendReminderDialog({
    super.key,
    required this.invoice,
    required this.customer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final controller = Get.find<DebtController>();
    final methods = controller.getReminderMethods(customer);

    return Dialog(
      backgroundColor: theme.McardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.activeColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.notifications_active_outlined,
                    color: theme.activeColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Send Reminder",
                        style: outfitBold(
                          fontSize: 20,
                          color: theme.MprimaryText,
                        ),
                      ),
                      Text(
                        "Request payment for #${invoice.jobId.substring(0, 8)}",
                        style: outfitMedium(
                          fontSize: 12,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Get.back(),
                  icon: Icon(
                    Icons.close,
                    color: theme.MsecondaryText,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Customer Info
            _buildInfoTile(
              theme,
              Icons.person_outline,
              "Customer",
              customer.name,
            ),
            const SizedBox(height: 12),
            _buildInfoTile(
              theme,
              Icons.request_quote_outlined,
              "Amount Due",
              invoice.amount,
              valueColor: theme.activeColor,
            ),
            if (invoice.lastReminderSent != null) ...[
              const SizedBox(height: 12),
              _buildInfoTile(
                theme,
                Icons.history,
                "Last Reminder",
                "${DateFormat('d MMM, HH:mm').format(invoice.lastReminderSent!)} (${invoice.reminderCount} sent)",
                valueColor: theme.warningText,
              ),
            ],

            const SizedBox(height: 24),
            Text(
              "Communication Channels",
              style: outfitBold(fontSize: 14, color: theme.MprimaryText),
            ),
            const SizedBox(height: 12),

            // Channels Status
            _buildChannelStatus(
              theme,
              Icons.email_outlined,
              "Email Reminder",
              methods['email']!,
              methods['prefEmail']!,
              methods['hasEmail']!,
              "Missing email address",
            ),
            const SizedBox(height: 8),
            _buildChannelStatus(
              theme,
              Icons.sms_outlined,
              "SMS Reminder",
              methods['sms']!,
              methods['prefSMS']!,
              methods['hasPhone']!,
              !methods['isPro']!
                  ? "SMS Addon Required"
                  : (!methods['hasCredits']!
                        ? "0 Credits left"
                        : "Missing phone number"),
            ),

            const SizedBox(height: 32),

            // Actions
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Get.back(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      "Cancel",
                      style: outfitBold(
                        color: theme.MsecondaryText,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: (methods['email']! || methods['sms']!)
                        ? () {
                            Get.back();
                            controller.sendReminder(
                              customer: customer,
                              invoice: invoice,
                            );
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.activeColor,
                      disabledBackgroundColor: theme.MstrokeColor.withOpacity(
                        0.5,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      "Send Now",
                      style: outfitBold(color: Colors.white, fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile(
    ThemeConfig theme,
    IconData icon,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.MsecondaryBackground.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.MsecondaryText),
          const SizedBox(width: 12),
          Text(
            label,
            style: outfitMedium(fontSize: 13, color: theme.MsecondaryText),
          ),
          const Spacer(),
          Text(
            value,
            style: outfitBold(
              fontSize: 13,
              color: valueColor ?? theme.MprimaryText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChannelStatus(
    ThemeConfig theme,
    IconData icon,
    String label,
    bool isWorking,
    bool isEnabled,
    bool hasData,
    String errorMsg,
  ) {
    final bool showWarning = isEnabled && !isWorking;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isWorking
              ? theme.successText.withOpacity(0.3)
              : (showWarning
                    ? theme.errorText.withOpacity(0.3)
                    : theme.MstrokeColor),
        ),
        color: isWorking
            ? theme.successBg.withOpacity(0.05)
            : (showWarning
                  ? theme.errorBg.withOpacity(0.05)
                  : Colors.transparent),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: isWorking
                ? theme.successText
                : (showWarning ? theme.errorText : theme.MsecondaryText),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: outfitBold(
                    fontSize: 13,
                    color: isWorking
                        ? theme.successText
                        : (showWarning
                              ? theme.errorText
                              : theme.MsecondaryText),
                  ),
                ),
                if (!isWorking && isEnabled)
                  Text(
                    errorMsg,
                    style: outfitMedium(fontSize: 10, color: theme.errorText),
                  ),
              ],
            ),
          ),
          if (isWorking)
            Icon(Icons.check_circle, size: 16, color: theme.successText)
          else if (!isEnabled)
            Text(
              "OFF",
              style: outfitBold(fontSize: 10, color: theme.MsecondaryText),
            )
          else
            Icon(Icons.warning_amber_rounded, size: 16, color: theme.errorText),
        ],
      ),
    );
  }
}
