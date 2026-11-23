import 'package:cloud_firestore/cloud_firestore.dart';

class EnquiryModel {
  final String id;
  final String address;
  final DateTime? createdAt;
  final String email;
  final String firstName;
  final String lastName;
  final String message;
  final String name;
  final String phone;
  final String status;
  final String infoRequest;
  final String additionalInfoFromCustomer;
  final List<String> customerPhotos;
  final DateTime? infoProvidedAt;
  final DateTime? infoRequestSentAt;
  final String siteVisitId;
  final String jobCardId;
  final String preferredContact;

  EnquiryModel({
    required this.id,
    required this.address,
    this.createdAt,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.message,
    required this.name,
    required this.phone,
    required this.status,
    required this.infoRequest,
    required this.additionalInfoFromCustomer,
    required this.customerPhotos,
    this.infoProvidedAt,
    this.infoRequestSentAt,
    this.siteVisitId = '',
    this.jobCardId = '',
    this.preferredContact = '',
  });

  factory EnquiryModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
    if (data == null) return EnquiryModel.empty(doc.id);
    
    return EnquiryModel(
      id: doc.id,
      address: data['address'] ?? '',
      createdAt: data['createdAt'] != null ? (data['createdAt'] as Timestamp).toDate() : null,
      email: data['email'] ?? '',
      firstName: data['firstName'] ?? '',
      lastName: data['lastName'] ?? '',
      message: data['message'] ?? '',
      name: data['name'] ?? '',
      phone: data['phone'] ?? '',
      status: data['status'] ?? 'New',
      infoRequest: data['infoRequest'] ?? '',
      additionalInfoFromCustomer: data['additionalInfoFromCustomer'] ?? '',
      customerPhotos: List<String>.from(data['customerPhotos'] ?? []),
      infoProvidedAt: data['infoProvidedAt'] != null ? (data['infoProvidedAt'] as Timestamp).toDate() : null,
      infoRequestSentAt: data['infoRequestSentAt'] != null ? (data['infoRequestSentAt'] as Timestamp).toDate() : null,
      siteVisitId: data['siteVisitId'] ?? '',
      jobCardId: data['jobCardId'] ?? '',
      preferredContact: (data['preferredContact'] ?? '').toString(),
    );
  }

  factory EnquiryModel.empty(String id) {
    return EnquiryModel(
      id: id,
      address: '',
      createdAt: null,
      email: '',
      firstName: '',
      lastName: '',
      message: '',
      name: '',
      phone: '',
      status: 'New',
      infoRequest: '',
      additionalInfoFromCustomer: '',
      customerPhotos: [],
      infoProvidedAt: null,
      infoRequestSentAt: null,
      siteVisitId: '',
      jobCardId: '',
      preferredContact: '',
    );
  }

  EnquiryModel copyWith({
    String? id,
    String? address,
    DateTime? createdAt,
    String? email,
    String? firstName,
    String? lastName,
    String? message,
    String? name,
    String? phone,
    String? status,
    String? infoRequest,
    String? additionalInfoFromCustomer,
    List<String>? customerPhotos,
    DateTime? infoProvidedAt,
    DateTime? infoRequestSentAt,
    String? siteVisitId,
    String? jobCardId,
    String? preferredContact,
  }) {
    return EnquiryModel(
      id: id ?? this.id,
      address: address ?? this.address,
      createdAt: createdAt ?? this.createdAt,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      message: message ?? this.message,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      status: status ?? this.status,
      infoRequest: infoRequest ?? this.infoRequest,
      additionalInfoFromCustomer: additionalInfoFromCustomer ?? this.additionalInfoFromCustomer,
      customerPhotos: customerPhotos ?? this.customerPhotos,
      infoProvidedAt: infoProvidedAt ?? this.infoProvidedAt,
      infoRequestSentAt: infoRequestSentAt ?? this.infoRequestSentAt,
      siteVisitId: siteVisitId ?? this.siteVisitId,
      jobCardId: jobCardId ?? this.jobCardId,
      preferredContact: preferredContact ?? this.preferredContact,
    );
  }
}
