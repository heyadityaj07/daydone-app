import 'package:cloud_firestore/cloud_firestore.dart';

class SiteVisit {
  final String id;
  final String customerId;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final String customerAddress;
  final String customerNotes;
  final String siteVisitNotes;
  final String notes;
  final String status; // 'scheduled', 'completed', 'converted'
  final DateTime? scheduledAt;
  final bool noTimeRequired;
  final String tenantId;
  final String jobCardId;

  SiteVisit({
    required this.id,
    this.customerId = '',
    this.customerName = '',
    this.customerEmail = '',
    this.customerPhone = '',
    this.customerAddress = '',
    this.customerNotes = '',
    this.siteVisitNotes = '',
    this.notes = '',
    this.status = 'scheduled',
    this.scheduledAt,
    this.noTimeRequired = false,
    this.tenantId = '',
    this.jobCardId = '',
  });

  factory SiteVisit.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    DateTime? scheduledAt;
    final raw =
        data['scheduledAt'] ??
        data['siteVisitDate'] ??
        data['scheduledDate'] ??
        data['date'] ??
        data['startDate'];

    if (raw is Timestamp) {
      scheduledAt = raw.toDate().toLocal();
    } else if (raw is String) {
      final str = raw.trim();
      if (str.isNotEmpty) {
        final parsed = DateTime.tryParse(str);
        if (parsed != null) {
          scheduledAt = parsed.toLocal();
        } else {
          final parts = str.split(RegExp(r'[/.-]'));
          if (parts.length == 3) {
            int? p1 = int.tryParse(parts[0]);
            int? p2 = int.tryParse(parts[1]);
            int? p3 = int.tryParse(parts[2]);
            if (p1 != null && p2 != null && p3 != null) {
              if (parts[0].length == 4) {
                scheduledAt = DateTime(p1, p2, p3);
              } else if (parts[2].length == 4) {
                scheduledAt = DateTime(p3, p2, p1);
              }
            }
          }
        }
      }
    } else if (raw is int) {
      scheduledAt = DateTime.fromMillisecondsSinceEpoch(raw).toLocal();
    } else if (raw is DateTime) {
      scheduledAt = raw.toLocal();
    }

    final bool noTimeRequired =
        data['noTimeRequired'] == true ||
        data['noTime'] == true ||
        data['isAllDay'] == true ||
        data['noDateRequired'] == true ||
        (data['scheduledTime'] == null &&
            data['time'] == null &&
            scheduledAt != null &&
            scheduledAt.hour == 0 &&
            scheduledAt.minute == 0);

    final String name =
        (data['customerName'] ??
                data['customer'] ??
                data['title'] ??
                data['name'])
            ?.toString() ??
        '';

    return SiteVisit(
      id: doc.id,
      customerId: data['customerId']?.toString() ?? '',
      customerName: name,
      customerEmail: data['customerEmail']?.toString() ?? '',
      customerPhone: data['customerPhone']?.toString() ?? '',
      customerAddress:
          (data['customerAddress'] ??
                  data['propertyAddress'] ??
                  data['address'])
              ?.toString() ??
          '',
      customerNotes: data['customerNotes']?.toString() ?? '',
      siteVisitNotes:
          (data['siteVisitNotes'] ?? data['description'])?.toString() ?? '',
      notes: data['notes']?.toString() ?? '',
      status: data['status']?.toString() ?? 'scheduled',
      scheduledAt: scheduledAt,
      noTimeRequired: noTimeRequired,
      tenantId: data['tenantId']?.toString() ?? '',
      jobCardId:
          (data['jobCardId'] ??
                  data['jobId'] ??
                  data['convertedJobId'] ??
                  data['convertedToJobId'] ??
                  data['convertedJob'])
              ?.toString() ??
          '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'customerId': customerId,
      'customerName': customerName,
      'customerEmail': customerEmail,
      'customerPhone': customerPhone,
      'customerAddress': customerAddress,
      'customerNotes': customerNotes,
      'siteVisitNotes': siteVisitNotes,
      'notes': notes,
      'status': status,
      'scheduledAt': scheduledAt != null
          ? Timestamp.fromDate(scheduledAt!)
          : null,
      'noTimeRequired': noTimeRequired,
      'tenantId': tenantId,
      'jobCardId': jobCardId,
    };
  }
}
