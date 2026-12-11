import 'package:cloud_firestore/cloud_firestore.dart';

class MaintenanceProgrammeModel {
  final String id;
  final String tenantId;
  final String customerId;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final String customerAddress;
  final String name;
  final int intervalMonths;
  final DateTime? dueDate;
  final int advanceNoticeDays;
  final String notes;
  final bool enabled;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  final Map<String, dynamic> rawData;

  MaintenanceProgrammeModel({
    required this.id,
    required this.tenantId,
    required this.customerId,
    required this.customerName,
    this.customerEmail = '',
    this.customerPhone = '',
    this.customerAddress = '',
    required this.name,
    this.intervalMonths = 12,
    this.dueDate,
    this.advanceNoticeDays = 30,
    this.notes = '',
    this.enabled = true,
    this.createdAt,
    this.updatedAt,
    this.rawData = const {},
  });

  bool get emailEnabled {
    if (rawData['channels'] is Map) {
      return rawData['channels']['email'] == true;
    }
    // Web may store as top-level fields
    if (rawData['emailEnabled'] is bool) return rawData['emailEnabled'] as bool;
    if (rawData['email'] is bool) return rawData['email'] as bool;
    return true;
  }

  bool get smsEnabled {
    if (rawData['channels'] is Map) {
      return rawData['channels']['sms'] == true;
    }
    // Web may store as top-level fields
    if (rawData['smsEnabled'] is bool) return rawData['smsEnabled'] as bool;
    if (rawData['sms'] is bool) return rawData['sms'] as bool;
    return false;
  }

  String get leadTimeUnit {
    if (rawData['leadTime'] is Map && rawData['leadTime']['unit'] != null) {
      return rawData['leadTime']['unit'].toString();
    }
    return (advanceNoticeDays % 7 == 0 && advanceNoticeDays > 0)
        ? 'weeks'
        : 'days';
  }

  int get leadTimeValue {
    if (rawData['leadTime'] is Map && rawData['leadTime']['value'] != null) {
      final val = rawData['leadTime']['value'];
      if (val is num) return val.toInt();
    }
    return (advanceNoticeDays % 7 == 0 && advanceNoticeDays > 0)
        ? advanceNoticeDays ~/ 7
        : advanceNoticeDays;
  }

  List<String> get skippedDates {
    if (rawData['skippedDates'] is List) {
      return (rawData['skippedDates'] as List)
          .map((e) => e.toString())
          .toList();
    }
    if (rawData['skippedServices'] is List) {
      return (rawData['skippedServices'] as List)
          .map((e) => e.toString())
          .toList();
    }
    return const [];
  }

  /// Returns whether the scheduled service represented by [dateKey] is skipped.
  /// Dates are stored as `yyyy-MM-dd` so this works for both current and
  /// legacy `skippedServices` records.
  bool isServiceSkipped(String dateKey) => skippedDates.contains(dateKey);

  String get repeatPreset {
    if (rawData['repeatPreset'] != null) {
      return rawData['repeatPreset'].toString();
    }
    if (rawData['recurrence'] is Map) {
      final rec = rawData['recurrence'];
      if (rec['frequency'] == 'custom' || rec['type'] == 'custom') {
        return 'custom';
      }
      final recurrenceFreq = (rec['frequency'] ?? rec['type'])?.toString();
      final recurrenceInterval =
          (rec['interval'] ?? rec['every'] ?? rec['period'])?.toString();
      if (recurrenceFreq != null && recurrenceInterval != null) {
        return '$recurrenceFreq-$recurrenceInterval';
      }
      // Handle named frequencies
      final freqLower = recurrenceFreq?.toLowerCase().trim();
      if (freqLower == 'quarterly') {
        return 'months-3';
      }
      if (freqLower == 'biannual' || freqLower == 'semi-annual') {
        return 'months-6';
      }
      if (freqLower == 'annually' ||
          freqLower == 'annual' ||
          freqLower == 'yearly') {
        return 'months-12';
      }
      if (freqLower == 'monthly') {
        return 'months-1';
      }
    }
    if (intervalMonths == 3) return 'months-3';
    if (intervalMonths == 6) return 'months-6';
    if (intervalMonths == 12) return 'months-12';
    if (intervalMonths == 24) return 'years-2';
    return 'custom';
  }

  String get repeatUnit {
    if (rawData['recurrence'] is Map) {
      final rec = rawData['recurrence'];
      if (rec['customInterval'] is Map &&
          rec['customInterval']['unit'] != null) {
        final u = rec['customInterval']['unit'].toString().toLowerCase().trim();
        if (u.isNotEmpty) return _normalizeUnit(u);
      }
      // Check 'frequency' and 'type' keys (web may use either)
      final unitFreq = (rec['frequency'] ?? rec['type'])
          ?.toString()
          .toLowerCase()
          .trim();
      if (unitFreq != null && unitFreq.isNotEmpty && unitFreq != 'custom') {
        return _normalizeUnit(unitFreq);
      }
      // Check 'unit' key directly on recurrence
      final unit = rec['unit']?.toString().toLowerCase().trim();
      if (unit != null && unit.isNotEmpty) {
        return _normalizeUnit(unit);
      }
    }
    if (rawData['repeatUnit'] != null) {
      return _normalizeUnit(
        rawData['repeatUnit'].toString().toLowerCase().trim(),
      );
    }
    final preset = repeatPreset;
    if (preset.startsWith('months')) return 'months';
    if (preset.startsWith('years')) return 'years';
    if (preset.startsWith('weeks')) return 'weeks';
    if (preset.startsWith('days')) return 'days';
    return 'months';
  }

  /// Normalizes frequency/unit strings from web variants to standard unit names.
  static String _normalizeUnit(String raw) {
    switch (raw) {
      case 'monthly':
      case 'month':
        return 'months';
      case 'quarterly':
        return 'months'; // quarterly handled via interval = 3
      case 'yearly':
      case 'annually':
      case 'annual':
      case 'year':
        return 'years';
      case 'weekly':
      case 'week':
        return 'weeks';
      case 'daily':
      case 'day':
        return 'days';
      default:
        return raw;
    }
  }

  int get repeatInterval {
    if (rawData['recurrence'] is Map) {
      final rec = rawData['recurrence'];
      if (rec['customInterval'] is Map &&
          rec['customInterval']['value'] != null) {
        final val = rec['customInterval']['value'];
        if (val is num && val > 0) return val.toInt();
      }
      // Check 'interval', 'every', 'period' (web may use any of these)
      for (final key in ['interval', 'every', 'period', 'count']) {
        if (rec[key] is num && (rec[key] as num) > 0) {
          return (rec[key] as num).toInt();
        }
      }
      // Handle frequency-based implicit intervals (e.g. "quarterly" = 3 months)
      final intervalFreq = (rec['frequency'] ?? rec['type'])
          ?.toString()
          .toLowerCase()
          .trim();
      if (intervalFreq == 'quarterly') {
        return 3;
      }
      if (intervalFreq == 'biannual' || intervalFreq == 'semi-annual') {
        return 6;
      }
      if (intervalFreq == 'annually' ||
          intervalFreq == 'annual' ||
          intervalFreq == 'yearly') {
        return 1;
      }
      if (intervalFreq == 'monthly') {
        return 1;
      }
      if (intervalFreq == 'weekly') {
        return 1;
      }
      if (intervalFreq == 'daily') {
        return 1;
      }
    }
    if (rawData['customValue'] is num && (rawData['customValue'] as num) > 0) {
      return (rawData['customValue'] as num).toInt();
    }
    final preset = repeatPreset;
    if (preset == 'months-3') return 3;
    if (preset == 'months-6') return 6;
    if (preset == 'months-12') return 12;
    if (preset == 'years-2') return 2;
    return intervalMonths > 0 ? intervalMonths : 12;
  }

  DateTime? get endDate {
    DateTime? parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val);
      return null;
    }

    if (rawData['recurrence'] is Map) {
      final rec = rawData['recurrence'];
      if (rec['endDate'] != null) {
        return parseDate(rec['endDate']);
      }
    }
    if (rawData['endDate'] != null) {
      return parseDate(rawData['endDate']);
    }
    return null;
  }

  String get channelsDisplay {
    final hasEmail = emailEnabled;
    final hasSms = smsEnabled;
    if (hasEmail && hasSms) return 'Email + SMS';
    if (hasSms) return 'SMS';
    return 'Email';
  }

  String get leadTimeDisplay {
    final unit = leadTimeUnit;
    final val = leadTimeValue;
    if (val == 0) return 'On the service date';
    final label = val == 1 ? unit.replaceFirst(RegExp(r's$'), '') : unit;
    return '$val $label before service';
  }

  String get intervalDisplay {
    final unit = repeatUnit;
    final interval = repeatInterval;
    final recurrence = rawData['recurrence'];
    final isCustom =
        recurrence is Map &&
        (recurrence['frequency'] == 'custom' ||
            recurrence['customInterval'] != null);
    // Presets read "Every month" / "Every year"; custom keeps the number.
    if (!isCustom && interval == 1) {
      if (unit == 'months') return 'Every month';
      if (unit == 'years') return 'Every year';
    }

    if (unit == 'days' || unit == 'day') {
      if (interval == 1) return 'Every 1 day';
      return 'Every $interval days';
    } else if (unit == 'weeks' || unit == 'week') {
      if (interval == 1) return 'Every 1 week';
      return 'Every $interval weeks';
    } else if (unit == 'years' || unit == 'year') {
      if (interval == 1) return 'Every 1 year';
      return 'Every $interval years';
    } else {
      if (interval == 1) return 'Every 1 month';
      return 'Every $interval months';
    }
  }

  factory MaintenanceProgrammeModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};

    DateTime? parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val);
      return null;
    }

    return MaintenanceProgrammeModel(
      id: doc.id,
      tenantId: data['tenantId'] ?? '',
      customerId: data['customerId'] ?? '',
      customerName: data['customerName'] ?? '',
      customerEmail: data['customerEmail'] ?? '',
      customerPhone: data['customerPhone'] ?? '',
      customerAddress: data['customerAddress'] ?? '',
      name:
          data['reminderName'] ??
          data['programmeName'] ??
          data['name'] ??
          'Annual Service',
      intervalMonths:
          (data['intervalMonths'] ??
                  (data['recurrence'] is Map
                      ? data['recurrence']['interval']
                      : 12))
              ?.toInt() ??
          12,
      dueDate:
          parseDate(data['dueDate']) ??
          (data['recurrence'] is Map
              ? parseDate(data['recurrence']['startDate'])
              : null),
      advanceNoticeDays:
          (data['advanceNoticeDays'] ??
                  (data['leadTime'] is Map
                      ? (data['leadTime']['unit'] == 'weeks'
                            ? (data['leadTime']['value'] ?? 4) * 7
                            : (data['leadTime']['value'] ?? 30))
                      : 30))
              .toInt(),
      notes: data['notes'] ?? data['customMessage'] ?? '',
      enabled: () {
        if (data['enabled'] != null) {
          if (data['enabled'] is bool) return data['enabled'] as bool;
          if (data['enabled'] is String) {
            return data['enabled'].toString().toLowerCase() == 'true';
          }
        }
        if (data['status'] != null) {
          final s = data['status'].toString().toLowerCase().trim();
          if (s == 'paused' ||
              s == 'off' ||
              s == 'disabled' ||
              s == 'inactive' ||
              s == 'archived') {
            return false;
          }
          if (s == 'active' || s == 'enabled') return true;
        }
        if (data['active'] is bool) return data['active'] as bool;
        if (data['isActive'] is bool) return data['isActive'] as bool;
        return true;
      }(),
      createdAt: parseDate(data['createdAt']),
      updatedAt: parseDate(data['updatedAt']),
      rawData: data,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'tenantId': tenantId,
      'customerId': customerId,
      'customerName': customerName,
      'customerEmail': customerEmail,
      'customerPhone': customerPhone,
      'customerAddress': customerAddress,
      'programmeName': name,
      'name': name,
      'intervalMonths': intervalMonths,
      'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
      'advanceNoticeDays': advanceNoticeDays,
      'notes': notes,
      'enabled': enabled,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  MaintenanceProgrammeModel copyWith({
    String? name,
    int? intervalMonths,
    DateTime? dueDate,
    int? advanceNoticeDays,
    String? notes,
    bool? enabled,
    Map<String, dynamic>? rawData,
  }) {
    return MaintenanceProgrammeModel(
      id: id,
      tenantId: tenantId,
      customerId: customerId,
      customerName: customerName,
      customerEmail: customerEmail,
      customerPhone: customerPhone,
      customerAddress: customerAddress,
      name: name ?? this.name,
      intervalMonths: intervalMonths ?? this.intervalMonths,
      dueDate: dueDate ?? this.dueDate,
      advanceNoticeDays: advanceNoticeDays ?? this.advanceNoticeDays,
      notes: notes ?? this.notes,
      enabled: enabled ?? this.enabled,
      createdAt: createdAt,
      updatedAt: updatedAt,
      rawData: rawData ?? this.rawData,
    );
  }
}
