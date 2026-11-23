import 'package:cloud_firestore/cloud_firestore.dart';

class PastEmployeeModel {
  final String id;
  final String fullName;
  final String email;
  final String phoneNumber;
  final int jobsAssigned;
  final int holidayAllowance;
  final DateTime? joinedAt;
  final DateTime? removedAt;
  final String reason;
  final String removedByName;
  final String role;
  final String tenantId;
  final Map<String, dynamic>? metadata;

  PastEmployeeModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    this.jobsAssigned = 0,
    this.holidayAllowance = 0,
    this.joinedAt,
    this.removedAt,
    this.reason = '',
    this.removedByName = '',
    this.role = 'employee',
    this.tenantId = '',
    this.metadata,
  });

  factory PastEmployeeModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return PastEmployeeModel(
      id: doc.id,
      fullName: data['fullName'] ?? 'Unknown',
      email: data['email'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      jobsAssigned: data['jobsAssigned'] ?? 0,
      holidayAllowance: data['holidayAllowance'] ?? 0,
      joinedAt: (data['joinedAt'] as Timestamp?)?.toDate(),
      removedAt: (data['removedAt'] as Timestamp?)?.toDate(),
      reason: data['reason'] ?? '',
      removedByName: data['removedByName'] ?? '',
      role: data['role'] ?? 'employee',
      tenantId: data['tenantId'] ?? '',
      metadata: data['metadata'] as Map<String, dynamic>?,
    );
  }

  String get duration {
    if (joinedAt == null || removedAt == null) return 'N/A';
    
    final difference = removedAt!.difference(joinedAt!);
    final months = (difference.inDays / 30).floor();
    
    if (months == 0) {
      final days = difference.inDays;
      if (days < 1) return 'less than a day';
      if (days == 1) return '1 day';
      return '$days days';
    } else {
      if (months == 1) return '1 month';
      return '$months months';
    }
  }
}
