/// Maintenance reminder rules, mirrored from the web
/// (`customerMaintenanceForm.js` and `maintenanceOccurrenceView.js`).
/// The backend owns scheduling; the app only builds what it accepts and
/// formats what it returns.
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

const reminderNameMaxLength = 120;
const customMessageMaxLength = 5000;

const _presets = {
  'months-3': ('months', 3),
  'months-6': ('months', 6),
  'months-12': ('months', 12),
  'years-2': ('years', 2),
};

String dateOnly(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

/// The values in the add / edit programme form.
class MaintenanceForm {
  String reminderName;
  String messageSource; // 'template' or 'custom'
  String templateId;
  String customMessage;
  String startDate; // yyyy-MM-dd, '' when unset
  String repeatPreset; // a key of _presets, or 'custom'
  String customValue;
  String customUnit;
  String endCondition; // 'never' or 'date'
  String endDate;
  String leadTimeValue;
  String leadTimeUnit; // 'days' or 'weeks'
  bool emailEnabled;
  bool smsEnabled;

  MaintenanceForm({
    this.reminderName = '',
    this.messageSource = 'template',
    this.templateId = '',
    this.customMessage = '',
    this.startDate = '',
    this.repeatPreset = 'months-3',
    this.customValue = '1',
    this.customUnit = 'months',
    this.endCondition = 'never',
    this.endDate = '',
    this.leadTimeValue = '4',
    this.leadTimeUnit = 'weeks',
    this.emailEnabled = true,
    this.smsEnabled = false,
  });

  /// Fills the form from a saved `maintenanceConfigurations` document.
  factory MaintenanceForm.fromConfiguration(Map<String, dynamic> config) {
    final recurrence = config['recurrence'] is Map
        ? config['recurrence'] as Map
        : null;
    final custom = recurrence?['customInterval'] as Map?;
    final channels = config['channels'] as Map?;
    final leadTime = config['leadTime'] as Map?;
    final isCustom = config['messageSource'] == 'custom';

    var preset = 'months-3';
    if (recurrence != null) {
      preset = 'custom';
      if (recurrence['frequency'] != 'custom' && custom == null) {
        for (final entry in _presets.entries) {
          if (entry.value.$1 == recurrence['frequency'] &&
              entry.value.$2 == recurrence['interval']) {
            preset = entry.key;
          }
        }
      }
    }

    return MaintenanceForm(
      reminderName: '${config['reminderName'] ?? ''}',
      messageSource: isCustom ? 'custom' : 'template',
      templateId: isCustom ? '' : '${config['templateId'] ?? ''}',
      customMessage: isCustom ? '${config['customMessage'] ?? ''}' : '',
      startDate: '${recurrence?['startDate'] ?? ''}',
      repeatPreset: preset,
      customValue: '${custom?['value'] ?? 1}',
      customUnit: '${custom?['unit'] ?? 'months'}',
      endCondition: recurrence?['endDate'] != null ? 'date' : 'never',
      endDate: '${recurrence?['endDate'] ?? ''}',
      leadTimeValue: '${leadTime?['value'] ?? 4}',
      leadTimeUnit: '${leadTime?['unit'] ?? 'weeks'}',
      emailEnabled: channels == null || channels['email'] == true,
      smsEnabled: channels?['sms'] == true,
    );
  }

  Map<String, dynamic> get recurrence {
    final preset = _presets[repeatPreset];
    final end = endCondition == 'date' && endDate.isNotEmpty ? endDate : null;
    final every = int.tryParse(customValue.trim()) ?? 0;
    final value = every > 0 ? every : 1;
    return {
      'frequency': preset?.$1 ?? 'custom',
      'interval': preset?.$2 ?? value,
      'startDate': startDate,
      'endDate': end,
      'customInterval': preset != null
          ? null
          : {'value': value, 'unit': customUnit},
    };
  }

  /// The first problem with the form, or null. [originalStartDate] lets an
  /// existing programme keep a start date that is now in the past.
  String? validate({required String today, String? originalStartDate}) {
    final name = reminderName.trim();
    if (name.isEmpty) return 'Name this service reminder.';
    if (name.length > reminderNameMaxLength) {
      return 'Keep the name to $reminderNameMaxLength characters or fewer.';
    }
    if (messageSource == 'custom') {
      final message = customMessage.trim();
      if (message.isEmpty) return 'Enter the reminder message.';
      if (message.length > customMessageMaxLength) {
        return 'Keep the message to $customMessageMaxLength characters or fewer.';
      }
    } else if (templateId.isEmpty) {
      return 'Choose a reminder message.';
    }
    if (startDate.isEmpty) return 'Choose the first service due date.';
    if (startDate != originalStartDate && startDate.compareTo(today) < 0) {
      return 'First service date cannot be in the past.';
    }
    if (repeatPreset == 'custom' &&
        (int.tryParse(customValue.trim()) ?? 0) < 1) {
      return 'Enter how many units to repeat.';
    }
    if (endCondition == 'date') {
      if (endDate.isEmpty) return 'Enter a valid end date.';
      if (endDate.compareTo(startDate) < 0) {
        return 'End date cannot be before the first service date.';
      }
    }
    // 0 is valid: remind on the service date.
    if ((int.tryParse(leadTimeValue.trim()) ?? -1) < 0) {
      return 'Enter how many days or weeks before the service.';
    }
    if (!emailEnabled && !smsEnabled) {
      return 'Turn on Email or SMS so the customer can be reminded.';
    }
    return null;
  }

  /// Payload for the `saveMaintenanceConfiguration` function.
  Map<String, dynamic> toPayload({
    required String tenantId,
    required String customerId,
    required String frontendUrl,
    String? configurationId,
  }) {
    final isCustom = messageSource == 'custom';
    return {
      'tenantId': tenantId,
      'customerId': customerId,
      'reminderName': reminderName.trim(),
      'messageSource': isCustom ? 'custom' : 'template',
      'templateId': isCustom ? null : templateId,
      'customMessage': isCustom ? customMessage.trim() : null,
      'enabled': true,
      'recurrence': recurrence,
      'leadTime': {
        'value': int.tryParse(leadTimeValue.trim()) ?? 0,
        'unit': leadTimeUnit == 'weeks' ? 'weeks' : 'days',
      },
      'channels': {'email': emailEnabled, 'sms': smsEnabled},
      'frontendUrl': frontendUrl,
      if (configurationId != null) 'configurationId': configurationId,
    };
  }
}

/// Payload that only turns a programme on or off. The schedule and message are
/// sent back exactly as stored.
Map<String, dynamic> toggleMaintenancePayload(
  Map<String, dynamic> config, {
  required String configurationId,
  required String tenantId,
  required String customerId,
  required String frontendUrl,
  required bool enabled,
}) {
  final payload = MaintenanceForm.fromConfiguration(config).toPayload(
    tenantId: tenantId,
    customerId: customerId,
    frontendUrl: frontendUrl,
    configurationId: configurationId,
  );
  final stored = config['recurrence'];
  if (stored is Map) payload['recurrence'] = Map<String, dynamic>.from(stored);
  payload['messageSource'] = config['messageSource'] ?? 'template';
  payload['templateId'] = config['templateId'];
  payload['customMessage'] = config['customMessage'];
  payload['enabled'] = enabled;
  return payload;
}

/// A delivery channel (email or SMS) of one reminder.
class ReminderChannel {
  final String status; // not_sent, sent, failed, skipped, retryable, processing
  final int attempts;
  final String? lastError;

  ReminderChannel(Map? channel)
    : status = switch (channel?['status']) {
        null || '' || 'pending' => 'not_sent',
        final value => '$value',
      },
      attempts = (channel?['attempts'] as num?)?.toInt() ?? 0,
      lastError = channel?['lastError']?.toString();

  /// The line shown in history, or null when nothing was attempted.
  String? describe(String name) {
    switch (status) {
      case 'not_sent':
        return null;
      case 'retryable':
        final attempt = attempts.clamp(1, 3);
        final count = attempts > 0 ? ' (Attempt $attempt of 3)' : '';
        return "$name Retrying$count. We'll try again automatically.";
      case 'failed':
        return '$name Failed. ${_failureReason(name)}';
      case 'sent':
        return '$name Sent';
      case 'skipped':
        return '$name Skipped';
      case 'processing':
        return '$name Sending';
      default:
        return '$name Not sent yet';
    }
  }

  // Raw provider errors are never shown.
  String _failureReason(String name) {
    if (attempts >= 3) {
      return name == 'Email'
          ? 'The email could not be delivered after several attempts.'
          : 'The SMS could not be delivered after several attempts.';
    }
    final text = (lastError ?? '').toLowerCase();
    if (text.isEmpty) return '';
    if (RegExp(
      r'invalid.*(email|phone|destination|recipient)|malformed|e\.164',
    ).hasMatch(text)) {
      return 'The contact details were invalid, so this could not be delivered.';
    }
    if (RegExp(r'unreachable|not reachable|unavailable|landline')
        .hasMatch(text)) {
      return 'The phone number could not be reached.';
    }
    if (RegExp(r'credit|trial|verif').hasMatch(text)) {
      return 'The message could not be sent. Please check your messaging settings.';
    }
    if (RegExp(r'exceeds maximum|too long').hasMatch(text)) {
      return 'The message could not be delivered.';
    }
    return 'Delivery failed.';
  }
}

bool isRetryingReminder(Map<String, dynamic> reminder) {
  if (reminder['lifecycleStatus'] != 'pending') return false;
  final channels = reminder['channels'] as Map?;
  return [channels?['email'], channels?['sms']].any(
    (c) => c is Map && c['enabled'] == true && c['status'] == 'retryable',
  );
}

String reminderStatusLabel(Map<String, dynamic> reminder) {
  if (isRetryingReminder(reminder)) return 'Retrying';
  return switch (reminder['lifecycleStatus']) {
    'sent' => 'Sent',
    'partially_sent' => 'Partly sent',
    'failed' => 'Failed',
    'cancelled' => 'Cancelled',
    'skipped' => 'Skipped',
    _ => 'Not sent yet',
  };
}

bool wasReminderSent(Map<String, dynamic> reminder) => const [
  'sent',
  'partially_sent',
].contains(reminder['lifecycleStatus']);

bool wasReminderViewed(Map<String, dynamic> reminder) {
  final view = reminder['view'];
  return view is Map &&
      (view['firstViewedAt'] != null || ((view['count'] as num?) ?? 0) > 0);
}

bool hasBookingRequest(Map<String, dynamic> reminder) {
  final booking = reminder['booking'];
  return booking is Map &&
      (booking['enquiryId'] != null || booking['submittedAt'] != null);
}

/// `2026-10-22` or a timestamp as `22 Oct 2026`.
String reminderDateLabel(dynamic value) {
  DateTime? date;
  if (value is Timestamp) date = value.toDate().toUtc();
  if (value is DateTime) date = value.toUtc();
  if (value is String) date = DateTime.tryParse(value);
  return date == null ? '—' : DateFormat('d MMM yyyy').format(date);
}
