import 'package:cloud_firestore/cloud_firestore.dart';

double _parseToDouble(dynamic value, {double defaultValue = 0.0}) {
  if (value == null) return defaultValue;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? defaultValue;
  return defaultValue;
}

class JobTask {
  String? id;
  String name;
  String description;
  String category;
  double quantity;
  double price;
  bool completed;
  String? jobId;
  String? tenantId;
  DateTime? createdAt;
  double? vatRate;
  bool isMandatory;
  bool showLinePricing;
  int order;
  String? groupId;
  String? sourceTemplateId;

  JobTask({
    this.id,
    required this.name,
    this.description = '',
    this.category = '',
    this.quantity = 1.0,
    this.price = 0.0,
    this.completed = false,
    this.jobId,
    this.tenantId,
    this.createdAt,
    this.vatRate,
    this.isMandatory = false,
    this.showLinePricing = true,
    this.order = 0,
    this.groupId,
    this.sourceTemplateId,
  });

  double get lineTotal => quantity * price;

  factory JobTask.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return JobTask(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      category: data['category'] ?? '',
      quantity: _parseToDouble(data['quantity'], defaultValue: 1.0),
      price: _parseToDouble(data['price']),
      completed: data['completed'] ?? false,
      jobId: data['jobId'],
      tenantId: data['tenantId'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      // Keep a missing VAT rate as null.  Callers can then apply the job's
      // saved/default rate, while an explicit 0% remains a real line-item rate.
      vatRate:
          data.containsKey('vatRate') ||
              data.containsKey('vat') ||
              data.containsKey('vat_rate')
          ? _parseToDouble(data['vatRate'] ?? data['vat'] ?? data['vat_rate'])
          : null,
      isMandatory: data['isMandatory'] ?? false,
      showLinePricing: data['showLinePricing'] ?? true,
      order: data['order'] ?? 0,
      groupId: (data['groupId'] ?? '').toString().trim().isEmpty
          ? null
          : data['groupId'].toString().trim(),
      sourceTemplateId: (data['sourceTemplateId'] ?? '').toString().trim().isEmpty
          ? null
          : data['sourceTemplateId'].toString().trim(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      if (id != null && id!.isNotEmpty) 'id': id,
      'name': name,
      'description': description,
      'category': category,
      'quantity': quantity,
      'price': price,
      'completed': completed,
      'jobId': jobId,
      'tenantId': tenantId,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : Timestamp.now(),
      'vatRate': vatRate,
      'isMandatory': isMandatory,
      'showLinePricing': showLinePricing,
      'order': order,
      if (groupId != null && groupId!.trim().isNotEmpty)
        'groupId': groupId!.trim(),
      if (sourceTemplateId != null && sourceTemplateId!.trim().isNotEmpty)
        'sourceTemplateId': sourceTemplateId!.trim(),
    };
  }
}
