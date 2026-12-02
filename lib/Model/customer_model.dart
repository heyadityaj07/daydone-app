import 'package:cloud_firestore/cloud_firestore.dart';

class Customer {
  final String id;
  final String name; // maps to fullName
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String jobType;
  final int activeJobs;
  final String status;

  // Aggregate fields
  final String location;
  final int totalJobs;
  final int completedJobs;
  final int upcomingJobs;
  final List<JobHistoryItem> jobHistory;

  final bool vatExempt;
  final String notes;
  final List<CustomerProperty> properties;
  final bool hasActiveMaintenanceReminder;

  Customer({
    required this.id,
    required this.name,
    this.firstName = '',
    this.lastName = '',
    required this.email,
    required this.phone,
    required this.jobType,
    required this.activeJobs,
    required this.status,
    this.location = '',
    this.totalJobs = 0,
    this.completedJobs = 0,
    this.upcomingJobs = 0,
    this.vatExempt = false,
    this.notes = '',
    this.jobHistory = const [],
    this.properties = const [],
    this.hasActiveMaintenanceReminder = false,
  });

  Customer copyWith({
    String? name,
    String? firstName,
    String? lastName,
    int? totalJobs,
    int? completedJobs,
    int? upcomingJobs,
    bool? vatExempt,
    String? notes,
    String? status,
    List<JobHistoryItem>? jobHistory,
    List<CustomerProperty>? properties,
    bool? hasActiveMaintenanceReminder,
  }) {
    return Customer(
      id: id,
      name: name ?? this.name,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email,
      phone: phone,
      jobType: jobType,
      activeJobs: activeJobs,
      status: status ?? this.status,
      location: location,
      totalJobs: totalJobs ?? this.totalJobs,
      completedJobs: completedJobs ?? this.completedJobs,
      upcomingJobs: upcomingJobs ?? this.upcomingJobs,
      vatExempt: vatExempt ?? this.vatExempt,
      notes: notes ?? this.notes,
      jobHistory: jobHistory ?? this.jobHistory,
      properties: properties ?? this.properties,
      hasActiveMaintenanceReminder:
          hasActiveMaintenanceReminder ?? this.hasActiveMaintenanceReminder,
    );
  }

  factory Customer.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    var propertiesData = data['properties'] as List<dynamic>?;
    List<CustomerProperty> properties = [];
    if (propertiesData != null) {
      properties = propertiesData.map((p) => CustomerProperty.fromMap(Map<String, dynamic>.from(p))).toList();
    }

    return Customer(
      id: doc.id,
      name: data['fullName'] ?? data['name'] ?? 'Unknown Customer',
      firstName: data['firstName'] ?? '',
      lastName: data['lastName'] ?? '',
      email: data['email'] ?? '',
      phone: data['phoneNumber'] ?? data['phone'] ?? '',
      jobType: data['type'] ?? 'General',
      activeJobs: (data['activeJobs'] ?? 0).toInt(),
      totalJobs: (data['activeJobs'] ?? 0).toInt(),
      completedJobs: (data['completedJobs'] ?? 0).toInt(),
      upcomingJobs: (data['activeJobs'] ?? 0).toInt(),
      status: data['status'] ?? 'Active',
      location: data['address'] ?? data['location'] ?? '',
      vatExempt: data['vatExempt'] ?? false,
      notes: data['notes'] ?? '',
      properties: properties,
      hasActiveMaintenanceReminder:
          data['hasActiveMaintenanceReminder'] ?? false,
    );
  }
}

class CustomerProperty {
  final String id;
  final String address;
  final String notes;
  final bool isPrimary;

  CustomerProperty({
    required this.id,
    required this.address,
    this.notes = '',
    this.isPrimary = false,
  });

  factory CustomerProperty.fromMap(Map<String, dynamic> map) {
    return CustomerProperty(
      id: map['id'] ?? '',
      address: map['address'] ?? '',
      notes: map['notes'] ?? '',
      isPrimary: map['isPrimary'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'address': address,
      'notes': notes,
      'isPrimary': isPrimary,
    };
  }
}


class JobHistoryItem {
  final String title;
  final DateTime dateTime;
  final String status;

  JobHistoryItem({
    required this.title,
    required this.dateTime,
    required this.status,
  });
}

