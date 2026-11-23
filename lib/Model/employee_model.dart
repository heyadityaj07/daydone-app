import 'package:cloud_firestore/cloud_firestore.dart';

class Employee {
  final String id;
  final String name; // display name (fullName or name or email)
  final String fullName;
  final String email;
  final String phoneNumber;
  final int jobsAssigned; // computed from jobs collection
  final bool hasCustomerAccess;
  final bool assignable;
  final int holidayAllowance;
  final int holidayRequests;
  final String status; // 'Active', 'Pending', 'Inactive'
  final String role;
  final DateTime? createdAt;
  final String? tenantId;
  final bool isPending; // true = came from invites collection
  final String initials;

  Employee({
    required this.id,
    required this.name,
    required this.fullName,
    required this.email,
    this.phoneNumber = '',
    this.jobsAssigned = 0,
    this.hasCustomerAccess = false,
    this.assignable = true,
    this.holidayAllowance = 25,
    this.holidayRequests = 0,
    required this.status,
    this.role = 'employee',
    this.createdAt,
    this.tenantId,
    this.isPending = false,
    required this.initials,
  });

  // Build from the 'users' collection (accepted employees)
  factory Employee.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final displayName = (data['fullName'] as String?)?.trim().isNotEmpty == true
        ? data['fullName'] as String
        : (data['name'] as String?)?.trim().isNotEmpty == true
        ? data['name'] as String
        : (data['email'] as String? ?? 'Unknown');

    final initials = displayName
        .split(' ')
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    final ts = data['createdAt'] ?? data['joinedAt'];
    DateTime? createdAt;
    if (ts is Timestamp) createdAt = ts.toDate();

    return Employee(
      id: doc.id,
      name: displayName,
      fullName: displayName,
      email: data['email'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      jobsAssigned: (data['jobsAssigned'] as num?)?.toInt() ?? 0,
      hasCustomerAccess:
          data['customerAccess'] ?? data['hasCustomerAccess'] ?? false,
      assignable: data['assignable'] ?? true,
      holidayAllowance: (data['holidayAllowance'] as num?)?.toInt() ?? 25,
      holidayRequests: (data['holidayRequests'] as num?)?.toInt() ?? 0,
      status: (data['isActive'] == false) ? 'Inactive' : 'Active',
      role: data['role'] ?? 'employee',
      createdAt: createdAt,
      tenantId: data['tenantId'],
      isPending: false,
      initials: initials.isEmpty ? '??' : initials,
    );
  }

  // Build from the 'invites' collection (pending invites)
  factory Employee.fromInvite(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final email = data['email'] as String? ?? '';
    final displayName = (data['name'] as String?)?.trim().isNotEmpty == true
        ? data['name'] as String
        : email;

    final initials = email
        .split('@')
        .first
        .substring(0, email.split('@').first.length.clamp(0, 2))
        .toUpperCase();

    final ts = data['createdAt'] ?? data['invitedAt'];
    DateTime? createdAt;
    if (ts is Timestamp) createdAt = ts.toDate();

    return Employee(
      id: doc.id,
      name: displayName,
      fullName: displayName,
      email: email,
      phoneNumber: data['phoneNumber'] ?? '',
      jobsAssigned: 0,
      hasCustomerAccess: false,
      assignable: true,
      holidayAllowance: (data['holidayAllowance'] as num?)?.toInt() ?? 25,
      holidayRequests: 0,
      status: 'Pending',
      role: data['role'] ?? 'employee',
      createdAt: createdAt,
      tenantId: data['tenantId'],
      isPending: true,
      initials: initials.isEmpty ? '??' : initials,
    );
  }

  /// Returns a copy with overridden jobsAssigned
  Employee copyWith({int? jobsAssigned}) {
    return Employee(
      id: id,
      name: name,
      fullName: fullName,
      email: email,
      phoneNumber: phoneNumber,
      jobsAssigned: jobsAssigned ?? this.jobsAssigned,
      hasCustomerAccess: hasCustomerAccess,
      assignable: assignable,
      holidayAllowance: holidayAllowance,
      holidayRequests: holidayRequests,
      status: status,
      role: role,
      createdAt: createdAt,
      tenantId: tenantId,
      isPending: isPending,
      initials: initials,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'fullName': fullName,
      'email': email,
      'phoneNumber': phoneNumber,
      'customerAccess': hasCustomerAccess,
      'assignable': assignable,
      'holidayAllowance': holidayAllowance,
      'role': role,
      'tenantId': tenantId,
    };
  }
}
