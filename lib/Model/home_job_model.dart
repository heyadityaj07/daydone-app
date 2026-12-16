import 'package:day_done/model/money.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:day_done/model/collectible.dart';

class HomeJobModel {
  final String id;
  final String jobid;
  final String jobReference; // ADDED
  final String title;
  final String description;
  final String customerName;
  final String customerId;
  final String customerAddress;
  final String customerNotes;
  final bool customerVatExempt;
  final DateTime? scheduledAt;
  final DateTime? createdAt;
  final DateTime? completedAt;
  final DateTime? updatedAt;
  final DateTime? invoiceSentAt;
  final String status;
  final String paymentStatus;
  final String paymentTerms;
  final double totalAmount;
  final double amountPaid;
  final double remainingAmount;
  final double materialTotal;
  final int materialCount;
  final bool invoiceSent;
  final bool isRecurring;
  final String tenantId;
  final List<dynamic>? tags;
  final List<dynamic>? tasks;
  final List<dynamic>? employeeTasks;
  final List<dynamic>? paymentRecords;
  final List<dynamic>? allowedPaymentMethods;
  final List<dynamic>? assignedEmployees; // ADDED
  final List<dynamic>? todos; // NEW
  final Map<String, dynamic>? accountingSync;
  final Map<String, dynamic>? vatSnapshot;
  final int automaticReminderCount;
  final DateTime? endDate;
  final bool flexibleDateEnabled;
  final DateTime? flexibleDateEnd;
  final DateTime? flexibleDateStart;
  final String internalNotes;
  final DateTime? lastAutomaticReminderSent;
  final DateTime? lastPaymentReminderEmailSent;
  final bool noTimeRequired;
  final String? scheduledTime;
  final String? scheduledEndTime;
  final bool noDateRequired;
  final int paymentReminderEmailCount;
  final bool pricesIncludeVAT;
  final DateTime? recurringEndDate;
  final String recurringFrequency;
  final dynamic recurringInterval;
  final String recurringEndCondition;
  final int recurringOccurrences;
  final bool sendQuote;
  final bool vatEnabled;
  final double vatRate;
  final List<String>? recurringDays;
  final String seriesId;
  final String propertyAddress; // NEW
  final String propertyId; // NEW
  final bool remind24Hrs; // NEW (renamed from remindCustomer24h)
  final bool requiresWasteManagement; // NEW
  final bool showDescriptionToEmployees; // NEW
  final String worksOrder; // NEW
  final String quoteMode; // NEW
  final String? discountType; // NEW
  final double? discountValue; // NEW
  final bool hasQuote; // NEW
  final String rejectionReason; // NEW
  final bool acceptedByClient; // NEW

  /// What is owed now (see `collectible.dart`), judged on the stored document.
  final bool isCollectible;
  final double collectibleDue;
  final bool awaitingDeposit;
  final String? skippedReason;
  final String? skippedPhotoUrl;
  final DateTime? skippedAt;
  final bool syncToAccounting;
  final String employeeJobNotes; // NEW
  final String siteVisitNotes; // NEW
  final bool includeTerms;
  final String? termsVersionId;
  final String? employeeTaskMode; // NEW: 'tasks' or 'todos'
  final Map<String, dynamic>? wasteManagement;
  final List<dynamic> lineItemGroups;
  final bool skipConfirmation;
  final bool bookingConfirmationSent;
  final DateTime? bookingConfirmationSentAt;
  final bool isSiteVisit;
  final String jobKind;
  final String? siteVisitId;
  final DateTime? siteVisitDate;
  final Map<String, dynamic>? origin;
  final bool convertedFromSiteVisit;

  DateTime? get effectiveScheduledDate {
    final date = isSiteVisit ? (siteVisitDate ?? scheduledAt) : scheduledAt;
    if (!isSiteVisit || date == null || scheduledTime == null) {
      return date;
    }

    final timeValue = scheduledTime!.trim();
    if (timeValue.isEmpty || timeValue == 'N/A' || timeValue == 'N/A:--') {
      return date;
    }
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})(?::\d{2})?\s*(AM|PM)?$',
      caseSensitive: false,
    ).firstMatch(timeValue);
    if (match == null) return date;

    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final meridiem = match.group(3)?.toUpperCase();
    if (hour > 23 || minute > 59) return date;
    if (meridiem != null) {
      if (hour < 1 || hour > 12) return date;
      if (meridiem == 'PM' && hour != 12) hour += 12;
      if (meridiem == 'AM' && hour == 12) hour = 0;
    }

    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  HomeJobModel({
    required this.id,
    required this.jobid,
    this.jobReference = '', // ADDED
    required this.title,
    this.description = '',
    this.customerName = 'Unknown Customer',
    this.customerId = '',
    this.customerAddress = '',
    this.customerNotes = '',
    this.customerVatExempt = false,
    this.scheduledAt,
    this.createdAt,
    this.completedAt,
    this.updatedAt,
    this.invoiceSentAt,
    this.status = 'pending',
    this.paymentStatus = 'pending',
    this.paymentTerms = '',
    this.totalAmount = 0.0,
    this.amountPaid = 0.0,
    this.remainingAmount = 0.0,
    this.materialTotal = 0.0,
    this.materialCount = 0,
    this.invoiceSent = false,
    this.isRecurring = false,
    this.tenantId = '',
    this.tags,
    this.tasks,
    this.employeeTasks, // ADDED
    this.paymentRecords,
    this.allowedPaymentMethods,
    this.assignedEmployees, // ADDED
    this.todos, // NEW
    this.accountingSync,
    this.vatSnapshot,
    this.automaticReminderCount = 0,
    this.endDate,
    this.flexibleDateEnabled = false,
    this.flexibleDateEnd,
    this.flexibleDateStart,
    this.internalNotes = '',
    this.lastAutomaticReminderSent,
    this.lastPaymentReminderEmailSent,
    this.noTimeRequired = false,
    this.scheduledTime,
    this.scheduledEndTime,
    this.noDateRequired = false,
    this.paymentReminderEmailCount = 0,
    this.pricesIncludeVAT = false,
    this.recurringEndDate,
    this.recurringFrequency = '',
    this.recurringInterval = '',
    this.recurringEndCondition = 'Never',
    this.recurringOccurrences = 1,
    this.sendQuote = false,
    this.vatEnabled = false,
    this.vatRate = 0.0,
    this.recurringDays,
    this.seriesId = '',
    this.propertyAddress = '', // NEW
    this.propertyId = '', // NEW
    this.remind24Hrs = false, // NEW
    this.requiresWasteManagement = false, // NEW
    this.showDescriptionToEmployees = true, // NEW
    this.worksOrder = '', // NEW
    this.quoteMode = 'none', // NEW
    this.discountType,
    this.discountValue,
    this.hasQuote = false, // NEW
    this.rejectionReason = '', // NEW
    this.acceptedByClient = false, // NEW
    this.isCollectible = false,
    this.collectibleDue = 0,
    this.awaitingDeposit = false,
    this.skippedReason,
    this.skippedPhotoUrl,
    this.skippedAt,
    this.syncToAccounting = true,
    this.employeeJobNotes = '', // NEW
    this.siteVisitNotes = '', // NEW
    this.includeTerms = false,
    this.termsVersionId,
    this.employeeTaskMode, // NEW
    this.wasteManagement,
    this.lineItemGroups = const [],
    this.skipConfirmation = false,
    this.bookingConfirmationSent = false,
    this.bookingConfirmationSentAt,
    this.isSiteVisit = false,
    this.jobKind = 'job',
    this.siteVisitId,
    this.siteVisitDate,
    this.origin,
    this.convertedFromSiteVisit = false,
  });

  /// Returns a web-consistent display label for [paymentStatus], mapping
  /// legacy or unset `'unpaid'` values to `'Pending'`.
  String get displayPaymentStatus {
    final normalized = paymentStatus.trim().toLowerCase();
    if (normalized.isEmpty ||
        normalized == 'unpaid' ||
        normalized == 'pending') {
      return 'Pending';
    }
    if (normalized == 'paid') return 'Paid';
    if (normalized == 'partial') return 'Partial';
    if (normalized == 'overdue') return 'Overdue';
    final spaced = normalized.replaceAll('_', ' ');
    return spaced[0].toUpperCase() + spaced.substring(1);
  }

  static double _parseDouble(dynamic value, {double fallback = 0.0}) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? fallback;
    return fallback;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      final str = value.trim();
      if (str.isEmpty) return null;
      final parsed = DateTime.tryParse(str);
      if (parsed != null) return parsed.toLocal();

      final parts = str.split(RegExp(r'[/.-]'));
      if (parts.length == 3) {
        int? p1 = int.tryParse(parts[0]);
        int? p2 = int.tryParse(parts[1]);
        int? p3 = int.tryParse(parts[2]);
        if (p1 != null && p2 != null && p3 != null) {
          if (parts[0].length == 4) {
            // YYYY-MM-DD
            return DateTime(p1, p2, p3);
          } else if (parts[2].length == 4) {
            // DD-MM-YYYY or DD/MM/YYYY
            return DateTime(p3, p2, p1);
          }
        }
      }
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return null;
  }

  static DateTime? _parseScheduledAt(Map<String, dynamic> data) {
    // If explicitly cleared to null, do not fallback to older dates
    if (data.containsKey('scheduledAt') && data['scheduledAt'] == null) {
      return null;
    }

    // 1. First, check if there's an explicit scheduledAt field
    final rawAt = data['scheduledAt'];
    final parsedAt = _parseDate(rawAt);
    if (parsedAt != null) return parsedAt;

    // 2. Fallback to other date fields
    final rawDate =
        data['scheduledDate'] ??
        data['startDate'] ??
        data['flexibleDateStart'] ??
        data['date'] ??
        data['scheduled_date'];
    DateTime? baseDate = _parseDate(rawDate);

    if (baseDate != null) {
      final rawTime = data['scheduledTime'];
      if (rawTime is String && rawTime.trim().isNotEmpty && rawTime != 'N/A') {
        try {
          final timeStr = rawTime.trim();
          final parts = timeStr.split(':');
          if (parts.length >= 2) {
            int hour = int.tryParse(parts[0]) ?? 0;
            int minute = int.tryParse(parts[1].split(' ')[0]) ?? 0;
            if (timeStr.toLowerCase().contains('pm') && hour < 12) hour += 12;
            if (timeStr.toLowerCase().contains('am') && hour == 12) hour = 0;
            return DateTime(
              baseDate.year,
              baseDate.month,
              baseDate.day,
              hour,
              minute,
            );
          }
        } catch (_) {}
      }
      return baseDate;
    }

    return null;
  }

  factory HomeJobModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return HomeJobModel.fromMap(data, doc.id);
  }

  factory HomeJobModel.fromMap(Map<String, dynamic> data, [String? id]) {
    final effectiveId = id ?? data['id'] ?? data['jobid'] ?? '';
    return HomeJobModel(
      id: effectiveId,
      jobid: data['jobid'] ?? effectiveId,
      jobReference: data['jobReference'] ?? data['jobRef'] ?? '',
      title: data['title'] ?? data['description'] ?? 'Untitled Job',
      description: data['description'] ?? '',
      customerName: data['customerName'] ?? 'Unknown Customer',
      customerId: data['customerId'] ?? '',
      customerAddress:
          data['customerAddress'] ??
          data['propertyAddress'] ??
          data['address'] ??
          '',
      customerNotes: data['customerNotes'] ?? '',
      customerVatExempt: data['customerVatExempt'] ?? false,
      scheduledAt: _parseScheduledAt(data),
      createdAt: _parseDate(data['createdAt']),
      completedAt: _parseDate(data['completedAt']),
      updatedAt: _parseDate(data['updatedAt']),
      invoiceSentAt: _parseDate(data['invoiceSentAt']),
      status: data['status'] ?? 'pending',
      paymentStatus: data['paymentStatus'] ?? 'pending',
      paymentTerms: data['paymentTerms'] == 'total'
          ? 'due_on_completion'
          : (data['paymentTerms'] ?? ''),
      totalAmount: _parseDouble(data['totalAmount']),
      amountPaid: _parseDouble(data['amountPaid']),
      remainingAmount: _parseDouble(data['remainingAmount']),
      materialTotal: _parseDouble(data['materialTotal']),
      materialCount: data['materialCount'] ?? 0,
      invoiceSent: data['invoiceSent'] ?? false,
      isRecurring: data['isRecurring'] ?? false,
      tenantId: data['tenantId'] ?? '',
      tags: data['tags'] is List ? data['tags'] as List<dynamic> : null,
      tasks: data['tasks'] is List ? data['tasks'] as List<dynamic> : null,
      employeeTasks: data['employeeTasks'] is List
          ? data['employeeTasks'] as List<dynamic>
          : null,
      paymentRecords: data['paymentRecords'] is List
          ? data['paymentRecords'] as List<dynamic>
          : null,
      allowedPaymentMethods: data['allowedPaymentMethods'] is List
          ? data['allowedPaymentMethods'] as List<dynamic>
          : null,
      assignedEmployees: data['assignedEmployees'] is List
          ? (data['assignedEmployees'] as List<dynamic>)
                .map((e) => e.toString())
                .toList()
          : (data['assignedEmployees'] != null
                ? [data['assignedEmployees'].toString()]
                : null),
      todos: data['todos'] is List ? data['todos'] as List<dynamic> : null,
      accountingSync: data['accountingSync'] is Map
          ? Map<String, dynamic>.from(data['accountingSync'] as Map)
          : null,
      vatSnapshot: data['vatSnapshot'] is Map
          ? Map<String, dynamic>.from(data['vatSnapshot'] as Map)
          : null,
      automaticReminderCount: data['automaticReminderCount'] ?? 0,
      endDate:
          _parseDate(data['endDate']) ??
          _parseDate(data['flexibleDateEnd']) ??
          _parseDate(data['scheduledEndAt']) ??
          _parseDate(data['scheduledEndDate']),
      flexibleDateEnabled: data['flexibleDateEnabled'] ?? false,
      flexibleDateEnd: _parseDate(data['flexibleDateEnd']),
      flexibleDateStart: _parseDate(data['flexibleDateStart']),
      internalNotes: data['internalNotes'] ?? '',
      lastAutomaticReminderSent: _parseDate(data['lastAutomaticReminderSent']),
      lastPaymentReminderEmailSent: _parseDate(
        data['lastPaymentReminderEmailSent'],
      ),
      noTimeRequired: (data['noDateRequired'] == true)
          ? true
          : (data['noTimeRequired'] ?? false),
      scheduledTime: data['scheduledTime']?.toString(),
      scheduledEndTime: data['scheduledEndTime']?.toString(),
      noDateRequired: data['noDateRequired'] ?? false,
      paymentReminderEmailCount: data['paymentReminderEmailCount'] ?? 0,
      pricesIncludeVAT: data.containsKey('pricesIncludeVAT')
          ? (data['pricesIncludeVAT'] == true ||
                data['pricesIncludeVAT'] == 'true')
          : (data['vatSnapshot'] is Map
                ? (data['vatSnapshot']['pricesIncludeVAT'] == true)
                : false),
      recurringEndDate: _parseDate(data['recurringEndDate']),
      recurringFrequency: data['recurringFrequency'] ?? '',
      recurringInterval:
          (data['recurringInterval'] ?? data['recurringInverval'] ?? 1)
              .toString(),
      recurringEndCondition: data['recurringEndCondition'] ?? 'Never',
      recurringOccurrences:
          int.tryParse(
            data['recurringTimes']?.toString() ??
                data['recurringOccurrences']?.toString() ??
                '1',
          ) ??
          1,
      sendQuote: data['sendQuote'] ?? false,
      vatEnabled: data.containsKey('vatEnabled')
          ? (data['vatEnabled'] == true || data['vatEnabled'] == 'true')
          : (data['vatSnapshot'] is Map
                ? (data['vatSnapshot']['enabled'] == true)
                : false),
      vatRate: data.containsKey('vatRate') && data['vatRate'] != null
          ? (data['vatRate'] as num).toDouble()
          : (data['vatSnapshot'] is Map
                    ? (data['vatSnapshot']['defaultRate'] as num?)?.toDouble()
                    : null) ??
                0.0,
      recurringDays: (data['recurringDays'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
      seriesId: data['seriesId'] ?? data['recurringJobId'] ?? '',
      propertyAddress: data['propertyAddress'] ?? '',
      propertyId: data['propertyId'] ?? '',
      remind24Hrs: data['remind24Hrs'] ?? data['remindCustomer24h'] ?? false,
      requiresWasteManagement: data['requiresWasteManagement'] ?? false,
      showDescriptionToEmployees: data['showDescriptionToEmployees'] ?? true,
      worksOrder: data['worksOrder'] ?? '',
      quoteMode: data['quoteMode'] ?? 'none',
      discountType: data['discountType'] == 'percent'
          ? 'percentage'
          : data['discountType'],
      discountValue: double.tryParse(data['discountValue']?.toString() ?? ''),
      hasQuote: data['hasQuote'] ?? false,
      rejectionReason: data['rejectionReason'] ?? '',
      acceptedByClient: data['acceptedByClient'] ?? false,
      isCollectible: isJobCollectible(data),
      collectibleDue: collectibleAmount(data),
      awaitingDeposit: isAwaitingDeposit(data),
      skippedReason: data['skippedReason'],
      skippedPhotoUrl: data['skippedPhotoUrl'],
      skippedAt: _parseDate(data['skippedAt']),
      syncToAccounting: data['syncToAccounting'] ?? true,
      employeeJobNotes: data['employeeJobNotes'] ?? '', // NEW
      siteVisitNotes: data['siteVisitNotes'] ?? '', // NEW
      includeTerms: data['includeTerms'] ?? false,
      termsVersionId: data['termsVersionId'],
      employeeTaskMode: data['employeeTaskMode'], // NEW
      wasteManagement: data['wasteManagement'] != null
          ? Map<String, dynamic>.from(data['wasteManagement'])
          : null,
      lineItemGroups: data['lineItemGroups'] is List
          ? List<dynamic>.from(data['lineItemGroups'])
          : [],
      skipConfirmation: data['skipConfirmation'] ?? false,
      bookingConfirmationSent:
          data['bookingConfirmationSent'] ?? data['confirmationSent'] ?? false,
      bookingConfirmationSentAt: _parseDate(
        data['bookingConfirmationSentAt'] ?? data['confirmationSentAt'],
      ),
      isSiteVisit: () {
        if (data['convertedFromSiteVisit'] == true ||
            data['isSiteVisit'] == false ||
            data['jobKind'] == 'job' ||
            data['jobType'] == 'job') {
          return false;
        }
        if (data['isSiteVisit'] == true ||
            data['jobKind'] == 'site_visit' ||
            data['jobType'] == 'site_visit' ||
            data['type'] == 'site_visit' ||
            data['status']?.toString().toLowerCase() == 'site visit') {
          return true;
        }
        final ref =
            (data['jobReference'] ?? data['title'])?.toString().toUpperCase() ??
            '';
        if (ref.startsWith('SV-')) {
          return true;
        }
        return false;
      }(),
      jobKind: () {
        if (data['convertedFromSiteVisit'] == true) return 'job';
        final rawKind = data['jobKind']?.toString();
        if (rawKind != null && rawKind.isNotEmpty) {
          return rawKind;
        }
        if (data['isSiteVisit'] == false) return 'job';
        if (data['isSiteVisit'] == true) return 'site_visit';
        final ref =
            (data['jobReference'] ?? data['title'])?.toString().toUpperCase() ??
            '';
        if (ref.startsWith('SV-')) return 'site_visit';
        return 'job';
      }(),
      siteVisitId:
          (data['origin'] is Map
              ? (data['origin'] as Map)['siteVisitId']?.toString()
              : null) ??
          data['siteVisitId']?.toString() ??
          data['site_visit_id']?.toString(),
      siteVisitDate: _parseDate(
        data['siteVisitDate'] ??
            data['site_visit_date'] ??
            data['scheduledAt'] ??
            data['scheduledDate'] ??
            data['scheduled_date'] ??
            data['startDate'] ??
            data['date'] ??
            data['visitDate'],
      ),
      origin: data['origin'] is Map
          ? Map<String, dynamic>.from(data['origin'] as Map)
          : null,
      convertedFromSiteVisit:
          data['convertedFromSiteVisit'] == true ||
          (data['origin'] is Map &&
              (data['origin'] as Map)['convertedFromSiteVisit'] == true),
    );
  }

  // Helper to get tasks (prefers employeeTasks like React)
  List<dynamic> get effectiveTasks {
    return employeeTasks ?? tasks ?? [];
  }

  double calculateQuoteTotal([List<dynamic>? quoteTasks]) {
    final activeTasks = (quoteTasks ?? effectiveTasks)
        .where(
          (task) =>
              task is Map &&
              task['status'] != 'deleted' &&
              (task['name'] ?? '').toString().trim().isNotEmpty,
        )
        .toList();

    // Without priced lines the stored total stands; it already has any
    // discount in it.
    final hasPricedTasks = activeTasks.any(
      (task) => (task as Map).containsKey('price'),
    );
    if (!hasPricedTasks) return totalAmount;

    return jobTotals(
      activeTasks.map((task) {
        final taskMap = Map<String, dynamic>.from(task as Map);
        final rawRate =
            taskMap['vatRate'] ?? taskMap['vat'] ?? taskMap['vat_rate'];
        final rate = !vatEnabled || customerVatExempt
            ? 0.0
            : rawRate == null || rawRate.toString().trim().isEmpty
            ? vatRate
            : _parseDouble(rawRate);
        return (
          amount:
              _parseDouble(taskMap['price']) *
              _parseDouble(taskMap['quantity'], fallback: 1.0),
          vatRate: rate,
        );
      }),
      pricesIncludeVAT: pricesIncludeVAT,
      discountType: discountType,
      discountValue: discountValue ?? 0,
    ).total;
  }

  HomeJobModel copyWith({
    String? id,
    String? jobid,
    String? jobReference, // ADDED
    String? title,
    String? description,
    String? customerName,
    String? customerId,
    String? customerAddress,
    String? customerNotes,
    bool? customerVatExempt,
    DateTime? scheduledAt,
    DateTime? createdAt,
    DateTime? completedAt,
    DateTime? updatedAt,
    DateTime? invoiceSentAt,
    String? status,
    String? paymentStatus,
    String? paymentTerms,
    double? totalAmount,
    double? amountPaid,
    double? remainingAmount,
    double? materialTotal,
    int? materialCount,
    bool? invoiceSent,
    bool? isRecurring,
    String? tenantId,
    List<dynamic>? tags,
    List<dynamic>? tasks,
    List<dynamic>? employeeTasks, // ADDED
    List<dynamic>? paymentRecords,
    List<dynamic>? allowedPaymentMethods,
    List<String>? assignedEmployees, // ADDED
    List<dynamic>? todos, // NEW
    Map<String, dynamic>? accountingSync,
    Map<String, dynamic>? vatSnapshot,
    int? automaticReminderCount,
    DateTime? endDate,
    bool? flexibleDateEnabled,
    DateTime? flexibleDateEnd,
    DateTime? flexibleDateStart,
    String? internalNotes,
    DateTime? lastAutomaticReminderSent,
    DateTime? lastPaymentReminderEmailSent,
    bool? noTimeRequired,
    String? scheduledTime,
    String? scheduledEndTime,
    bool? noDateRequired,
    int? paymentReminderEmailCount,
    bool? pricesIncludeVAT,
    DateTime? recurringEndDate,
    String? recurringFrequency,
    String? recurringInterval,
    String? recurringEndCondition,
    int? recurringOccurrences,
    bool? sendQuote,
    bool? vatEnabled,
    double? vatRate,
    List<String>? recurringDays,
    String? seriesId,
    String? propertyAddress,
    String? propertyId,
    bool? remind24Hrs,
    bool? requiresWasteManagement,
    bool? showDescriptionToEmployees,
    String? worksOrder,
    String? quoteMode,
    String? discountType,
    double? discountValue,
    bool? hasQuote,
    String? rejectionReason,
    bool? acceptedByClient,
    String? skippedReason,
    String? skippedPhotoUrl,
    DateTime? skippedAt,
    bool? syncToAccounting,
    String? employeeJobNotes, // NEW
    String? siteVisitNotes, // NEW
    bool? includeTerms,
    String? termsVersionId,
    Map<String, dynamic>? wasteManagement,
    List<dynamic>? lineItemGroups,
    bool? skipConfirmation,
    bool? bookingConfirmationSent,
    DateTime? bookingConfirmationSentAt,
    bool? isSiteVisit,
    String? jobKind,
    String? siteVisitId,
    DateTime? siteVisitDate,
    Map<String, dynamic>? origin,
    bool clearScheduledAt = false,
    bool clearEndDate = false,
    bool clearScheduledTime = false,
  }) {
    return HomeJobModel(
      id: id ?? this.id,
      jobid: jobid ?? this.jobid,
      jobReference: jobReference ?? this.jobReference, // ADDED
      title: title ?? this.title,
      description: description ?? this.description,
      customerName: customerName ?? this.customerName,
      customerId: customerId ?? this.customerId,
      customerAddress: customerAddress ?? this.customerAddress,
      customerNotes: customerNotes ?? this.customerNotes,
      customerVatExempt: customerVatExempt ?? this.customerVatExempt,
      scheduledAt: clearScheduledAt ? null : (scheduledAt ?? this.scheduledAt),
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      invoiceSentAt: invoiceSentAt ?? this.invoiceSentAt,
      status: status ?? this.status,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentTerms: paymentTerms ?? this.paymentTerms,
      totalAmount: totalAmount ?? this.totalAmount,
      amountPaid: amountPaid ?? this.amountPaid,
      remainingAmount: remainingAmount ?? this.remainingAmount,
      materialTotal: materialTotal ?? this.materialTotal,
      materialCount: materialCount ?? this.materialCount,
      invoiceSent: invoiceSent ?? this.invoiceSent,
      isRecurring: isRecurring ?? this.isRecurring,
      tenantId: tenantId ?? this.tenantId,
      tags: tags ?? this.tags,
      tasks: tasks ?? this.tasks,
      employeeTasks: employeeTasks ?? this.employeeTasks, // ADDED
      paymentRecords: paymentRecords ?? this.paymentRecords,
      allowedPaymentMethods:
          allowedPaymentMethods ?? this.allowedPaymentMethods,
      assignedEmployees: assignedEmployees ?? this.assignedEmployees, // ADDED
      todos: todos ?? this.todos, // NEW
      accountingSync: accountingSync ?? this.accountingSync,
      vatSnapshot: vatSnapshot ?? this.vatSnapshot,
      automaticReminderCount:
          automaticReminderCount ?? this.automaticReminderCount,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      flexibleDateEnabled: flexibleDateEnabled ?? this.flexibleDateEnabled,
      flexibleDateEnd: flexibleDateEnd ?? this.flexibleDateEnd,
      flexibleDateStart: flexibleDateStart ?? this.flexibleDateStart,
      internalNotes: internalNotes ?? this.internalNotes,
      lastAutomaticReminderSent:
          lastAutomaticReminderSent ?? this.lastAutomaticReminderSent,
      lastPaymentReminderEmailSent:
          lastPaymentReminderEmailSent ?? this.lastPaymentReminderEmailSent,
      noTimeRequired:
          noTimeRequired ??
          ((noDateRequired ?? this.noDateRequired)
              ? true
              : this.noTimeRequired),
      scheduledTime: clearScheduledTime
          ? null
          : (scheduledTime ?? this.scheduledTime),
      scheduledEndTime: scheduledEndTime ?? this.scheduledEndTime,
      noDateRequired: noDateRequired ?? this.noDateRequired,
      paymentReminderEmailCount:
          paymentReminderEmailCount ?? this.paymentReminderEmailCount,
      pricesIncludeVAT: pricesIncludeVAT ?? this.pricesIncludeVAT,
      recurringEndDate: recurringEndDate ?? this.recurringEndDate,
      recurringFrequency: recurringFrequency ?? this.recurringFrequency,
      recurringInterval: recurringInterval ?? this.recurringInterval,
      recurringEndCondition:
          recurringEndCondition ?? this.recurringEndCondition,
      recurringOccurrences: recurringOccurrences ?? this.recurringOccurrences,
      sendQuote: sendQuote ?? this.sendQuote,
      vatEnabled: vatEnabled ?? this.vatEnabled,
      vatRate: vatRate ?? this.vatRate,
      recurringDays: recurringDays ?? this.recurringDays,
      seriesId: seriesId ?? this.seriesId,
      propertyAddress: propertyAddress ?? this.propertyAddress,
      propertyId: propertyId ?? this.propertyId,
      remind24Hrs: remind24Hrs ?? this.remind24Hrs,
      requiresWasteManagement:
          requiresWasteManagement ?? this.requiresWasteManagement,
      showDescriptionToEmployees:
          showDescriptionToEmployees ?? this.showDescriptionToEmployees,
      worksOrder: worksOrder ?? this.worksOrder,
      quoteMode: quoteMode ?? this.quoteMode,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      hasQuote: hasQuote ?? this.hasQuote,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      acceptedByClient: acceptedByClient ?? this.acceptedByClient,
      isCollectible: isCollectible,
      collectibleDue: collectibleDue,
      awaitingDeposit: awaitingDeposit,
      skippedReason: skippedReason ?? this.skippedReason,
      skippedPhotoUrl: skippedPhotoUrl ?? this.skippedPhotoUrl,
      skippedAt: skippedAt ?? this.skippedAt,
      syncToAccounting: syncToAccounting ?? this.syncToAccounting,
      employeeJobNotes: employeeJobNotes ?? this.employeeJobNotes, // NEW
      siteVisitNotes: siteVisitNotes ?? this.siteVisitNotes, // NEW
      includeTerms: includeTerms ?? this.includeTerms,
      termsVersionId: termsVersionId ?? this.termsVersionId,
      wasteManagement: wasteManagement ?? this.wasteManagement,
      lineItemGroups: lineItemGroups ?? this.lineItemGroups,
      skipConfirmation: skipConfirmation ?? this.skipConfirmation,
      bookingConfirmationSent:
          bookingConfirmationSent ?? this.bookingConfirmationSent,
      bookingConfirmationSentAt:
          bookingConfirmationSentAt ?? this.bookingConfirmationSentAt,
      isSiteVisit: isSiteVisit ?? this.isSiteVisit,
      jobKind: jobKind ?? this.jobKind,
      siteVisitId: siteVisitId ?? this.siteVisitId,
      siteVisitDate: siteVisitDate ?? this.siteVisitDate,
      origin: origin ?? this.origin,
      convertedFromSiteVisit: convertedFromSiteVisit ?? convertedFromSiteVisit,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'convertedFromSiteVisit': convertedFromSiteVisit,
      'isSiteVisit': isSiteVisit,
      'jobid': jobid,
      'jobReference': jobReference, // ADDED
      'title': title,
      'description': description,
      'customerName': customerName,
      'customerId': customerId,
      'customerAddress': customerAddress,
      'customerNotes': customerNotes,
      'customerVatExempt': customerVatExempt,
      'scheduledAt': scheduledAt,
      'createdAt': createdAt,
      'completedAt': completedAt,
      'updatedAt': updatedAt,
      'invoiceSentAt': invoiceSentAt,
      'status': status,
      'paymentStatus': paymentStatus,
      'paymentTerms': paymentTerms,
      'totalAmount': totalAmount,
      'amountPaid': amountPaid,
      'remainingAmount': remainingAmount,
      'materialTotal': materialTotal,
      'materialCount': materialCount,
      'invoiceSent': invoiceSent,
      'isRecurring': isRecurring,
      'tenantId': tenantId,
      'tags': tags,
      'tasks': tasks,
      'employeeTasks': employeeTasks, // ADDED
      'paymentRecords': paymentRecords,
      'allowedPaymentMethods': allowedPaymentMethods,
      'assignedEmployees': assignedEmployees, // ADDED
      'todos': todos, // NEW
      'accountingSync': accountingSync,
      'vatSnapshot': vatSnapshot,
      'automaticReminderCount': automaticReminderCount,
      'endDate': endDate,
      'scheduledEndAt': endDate != null ? Timestamp.fromDate(endDate!) : null,
      'scheduledEndDate': endDate != null
          ? DateFormat('yyyy-MM-dd').format(endDate!)
          : null,
      'flexibleDateEnabled': flexibleDateEnabled,
      'flexibleDateEnd': flexibleDateEnd,
      'flexibleDateStart': flexibleDateStart,
      'internalNotes': internalNotes,
      'lastAutomaticReminderSent': lastAutomaticReminderSent,
      'lastPaymentReminderEmailSent': lastPaymentReminderEmailSent,
      'noTimeRequired': noTimeRequired,
      'scheduledTime': scheduledTime,
      if (scheduledEndTime != null) 'scheduledEndTime': scheduledEndTime,
      'noDateRequired': noDateRequired,
      'paymentReminderEmailCount': paymentReminderEmailCount,
      'pricesIncludeVAT': pricesIncludeVAT,
      'recurringEndDate': recurringEndDate != null
          ? DateFormat('yyyy-MM-dd').format(recurringEndDate!)
          : null,
      'recurringFrequency': recurringFrequency,
      'recurringInterval': recurringInterval,
      'recurringEndCondition': recurringEndCondition,
      'recurringOccurrences': recurringOccurrences,
      'sendQuote': sendQuote,
      'vatEnabled': vatEnabled,
      'vatRate': vatRate,
      'recurringDays': recurringDays,
      'seriesId': seriesId,
      'recurringJobId': seriesId,
      'propertyAddress': propertyAddress,
      'propertyId': propertyId,
      'remind24Hrs': remind24Hrs,
      'requiresWasteManagement': requiresWasteManagement,
      'showDescriptionToEmployees': showDescriptionToEmployees,
      'worksOrder': worksOrder,
      'quoteMode': quoteMode,
      // Stored as the web reads it; it ignores a discount saved as
      // 'percentage'.
      'discountType': discountType == 'percentage' ? 'percent' : discountType,
      'discountValue': discountValue,
      'hasQuote': hasQuote,
      'rejectionReason': rejectionReason,
      'acceptedByClient': acceptedByClient,
      'skippedReason': skippedReason,
      'skippedPhotoUrl': skippedPhotoUrl,
      'skippedAt': skippedAt,
      'syncToAccounting': syncToAccounting,
      'employeeJobNotes': employeeJobNotes, // NEW
      'siteVisitNotes': siteVisitNotes, // NEW
      'includeTerms': includeTerms,
      'termsVersionId': termsVersionId,
      'wasteManagement': wasteManagement,
      'lineItemGroups': lineItemGroups,
      'skipConfirmation': skipConfirmation,
      'bookingConfirmationSent': bookingConfirmationSent,
      'bookingConfirmationSentAt': bookingConfirmationSentAt != null
          ? Timestamp.fromDate(bookingConfirmationSentAt!)
          : null,
      'jobKind': jobKind,
      'origin': origin,
      'siteVisitId': siteVisitId,
      'siteVisitDate': siteVisitDate != null
          ? Timestamp.fromDate(siteVisitDate!)
          : null,
    };
  }
}
