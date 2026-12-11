import 'package:flutter/material.dart';

import '../../../configure/frontfamily.dart';
import '../../../configure/theme_helper.dart';
import '../../../model/maintenance_rules.dart';

/// Service history of one programme: one card per reminder, same as the web.
class MaintenanceHistoryList extends StatelessWidget {
  const MaintenanceHistoryList({super.key, required this.reminders});

  final List<Map<String, dynamic>> reminders;

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final muted = outfitRegular(fontSize: 12, color: theme.MsecondaryText);

    if (reminders.isEmpty) {
      return Text('No reminder history yet.', style: muted);
    }

    final sorted = [...reminders]
      ..sort((a, b) => '${a['dueDate']}'.compareTo('${b['dueDate']}'));
    final sent = sorted.where(wasReminderSent).length;
    final viewed = sorted.where(wasReminderViewed).length;
    final bookings = sorted.where(hasBookingRequest).length;

    return ListView(
      shrinkWrap: true,
      children: [
        Text(
          '${sorted.length} cycle${sorted.length == 1 ? '' : 's'} · $sent sent · '
          '$viewed viewed · $bookings booking${bookings == 1 ? '' : 's'} requested',
          style: muted,
        ),
        const SizedBox(height: 10),
        ...sorted.map((reminder) => _card(theme, reminder, muted)),
      ],
    );
  }

  Widget _card(
    ThemeConfig theme,
    Map<String, dynamic> reminder,
    TextStyle muted,
  ) {
    final status = reminderStatusLabel(reminder);
    final wasSent = wasReminderSent(reminder);
    final channels = reminder['channels'] as Map?;
    final channelLines = [
      ReminderChannel(channels?['email'] as Map?).describe('Email'),
      ReminderChannel(channels?['sms'] as Map?).describe('SMS'),
    ].nonNulls;
    final enquiryId = (reminder['booking'] as Map?)?['enquiryId'];
    final color = switch (status) {
      'Sent' => const Color(0xFF16A34A),
      'Partly sent' => const Color(0xFF2563EB),
      'Failed' => const Color(0xFFDC2626),
      'Retrying' => const Color(0xFFD97706),
      _ => theme.MsecondaryText,
    };

    String yesNo(bool value) => value ? 'Yes' : 'No';
    Widget line(String text) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        text,
        style: outfitRegular(fontSize: 13, color: theme.MprimaryText),
      ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${reminderDateLabel(reminder['dueDate'])} service',
                  style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: outfitMedium(fontSize: 12, color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Send date ${reminderDateLabel(reminder['sendAt'])}',
            style: muted,
          ),
          line(
            'Sent: ${yesNo(wasSent)}'
            '${status == 'Sent' ? '' : ' (${status.toLowerCase()})'}',
          ),
          line('Viewed: ${yesNo(wasReminderViewed(reminder))}'),
          line('Booking requested: ${yesNo(hasBookingRequest(reminder))}'),
          const SizedBox(height: 6),
          Text(
            'Message: ${reminder['messageSource'] == 'custom' ? 'custom' : 'saved template'}',
            style: muted,
          ),
          ...channelLines.map((text) => Text(text, style: muted)),
          if (reminder['cancelReason'] != null)
            Text('Cancelled: ${reminder['cancelReason']}', style: muted),
          if (enquiryId != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Enquiry $enquiryId raised. View it in Enquiries to schedule it as a new job.',
                style: outfitRegular(
                  fontSize: 12,
                  color: const Color(0xFF2563EB),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
