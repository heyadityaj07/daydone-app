import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class JobModel {
  final String id;
  final String title;
  final String jobReference;
  String client;
  final String customer;
  final DateTime? scheduledAt;
  final DateTime? createdAt;
  final String status;
  final Color statusColor;
  final double totalAmount;
  String date = '';
  double progress = 0.0;
  int totalTasks = 0;
  int completedTasks = 0;
  final List<dynamic>? paymentRecords;
  final List<dynamic> lineItemGroups;

  JobModel({
    required this.id,
    required this.title,
    this.jobReference = '',
    this.customer = 'Unknown Customer',
    this.client = '',
    this.scheduledAt,
    this.createdAt,
    this.status = 'pending',
    this.statusColor = Colors.grey,
    this.totalAmount = 0.0,
    this.totalTasks = 0,
    this.completedTasks = 0,
    this.date = '',
    this.progress = 0.0,
    this.paymentRecords,
    this.lineItemGroups = const [],
  });

  factory JobModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    String status =
        (data['status'] ?? 'pending').toString().toLowerCase().trim();
    String customerName =
        data['customerName'] ?? data['client'] ?? 'Unknown Customer';
    DateTime? scheduledAt;

    // Web logic: canonical scheduled date comes strictly from scheduledAt
    // Web: `if (!job.scheduledAt?.seconds) return;`
    final rawAt = data['scheduledAt'];
    if (rawAt is Timestamp) {
      scheduledAt = rawAt.toDate();
    } else if (rawAt is Map &&
        (rawAt['seconds'] != null || rawAt['_seconds'] != null)) {
      final s = rawAt['seconds'] ?? rawAt['_seconds'];
      if (s is int) {
        scheduledAt = DateTime.fromMillisecondsSinceEpoch(s * 1000);
      }
    } else if (rawAt is int) {
      scheduledAt = rawAt > 100000000000
          ? DateTime.fromMillisecondsSinceEpoch(rawAt)
          : DateTime.fromMillisecondsSinceEpoch(rawAt * 1000);
    } else if (rawAt is String && rawAt.trim().isNotEmpty) {
      scheduledAt = DateTime.tryParse(rawAt.trim())?.toLocal();
    }

    double parseDouble(dynamic val) {
      if (val == null) return 0.0;
      if (val is num) return val.toDouble();
      if (val is String) {
        return double.tryParse(val.replaceAll(RegExp(r'[^\d.-]'), '')) ?? 0.0;
      }
      return 0.0;
    }

    return JobModel(
      id: doc.id,
      title: data['title'] ?? data['description'] ?? 'Untitled Job',
      jobReference: data['jobReference'] ?? '',
      customer: customerName,
      client: customerName,
      scheduledAt: scheduledAt,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      status: status,
      statusColor: status == 'completed'
          ? Colors.green
          : (status == 'scheduled' ? Colors.blue : Colors.orange),
      totalAmount: parseDouble(data['totalAmount']),
      paymentRecords: data['paymentRecords'],
      totalTasks: data['totalTasks'] ?? 0,
      completedTasks: data['completedTasks'] ?? 0,
      date: scheduledAt?.toString() ?? '',
      lineItemGroups: data['lineItemGroups'] ?? [],
    );
  }
}
