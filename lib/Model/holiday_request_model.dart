import 'package:cloud_firestore/cloud_firestore.dart';

class HolidayRequest {
  final String id;
  final String employeeName;
  final String employeeEmail;
  final String employeeId;
  final DateTime startDate;
  final DateTime endDate;
  final String duration;
  final String note;
  String status; // 'pending', 'approved', 'rejected'
  final DateTime requestedAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final String tenantId;

  HolidayRequest({
    required this.id,
    required this.employeeName,
    required this.employeeEmail,
    required this.employeeId,
    required this.startDate,
    required this.endDate,
    required this.duration,
    required this.note,
    required this.requestedAt,
    this.status = 'pending',
    this.reviewedAt,
    this.reviewedBy,
    required this.tenantId,
  });

  factory HolidayRequest.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>? ?? {};

    DateTime parseDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is DateTime) return v;
      if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
      return DateTime.now();
    }

    return HolidayRequest(
      id: doc.id,
      employeeName: data['employeeName'] ?? '',
      employeeEmail: data['employeeEmail'] ?? '',
      employeeId: data['employeeId'] ?? '',
      startDate: parseDate(data['startDate']),
      endDate: parseDate(data['endDate'] ?? data['startDate']),
      duration: data['totalDays']?.toString() ??
          data['duration']?.toString() ??
          '1',
      note: data['reason'] ?? data['note'] ?? '',
      status: data['status'] ?? 'pending',
      requestedAt: data['requestedAt'] != null
          ? parseDate(data['requestedAt'])
          : DateTime.now(),
      reviewedAt: data['reviewedAt'] != null
          ? parseDate(data['reviewedAt'])
          : null,
      reviewedBy: data['reviewedBy'],
      tenantId: data['tenantId'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'employeeName': employeeName,
      'employeeEmail': employeeEmail,
      'employeeId': employeeId,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'totalDays': int.tryParse(duration) ?? 0,
      'reason': note,
      'status': status,
      'requestedAt': Timestamp.fromDate(requestedAt),
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
      'reviewedBy': reviewedBy,
      'tenantId': tenantId,
    };
  }
}
