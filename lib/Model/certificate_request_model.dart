import 'package:cloud_firestore/cloud_firestore.dart';

/// Status constants for the certificate lifecycle
class CertificateStatus {
  static const String draft = 'draft';
  static const String awaitingCustomerSignature = 'awaiting_customer_signature';
  static const String completed = 'completed';
}

/// Completion scenario constants
class CompletionScenario {
  static const String bothOnSite = 'both_on_site';
  static const String customerRemote = 'customer_remote';
}

/// Signature data model
class CertificateSignature {
  final String? signature; // base64 image data
  final String name;
  final String date;
  final DateTime? timestamp;

  CertificateSignature({
    this.signature,
    required this.name,
    required this.date,
    this.timestamp,
  });

  factory CertificateSignature.fromMap(Map<String, dynamic> data) {
    return CertificateSignature(
      signature: data['signature'],
      name: data['name'] ?? '',
      date: data['date'] ?? '',
      timestamp: data['timestamp'] is Timestamp
          ? (data['timestamp'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'signature': signature,
      'name': name,
      'date': date,
      'timestamp': timestamp != null ? Timestamp.fromDate(timestamp!) : null,
    };
  }
}

/// Full certificate request model matching the Firestore schema
///
/// Status flow:
/// [draft] → [awaiting_customer_signature] (optional) → [completed]
class CertificateRequest {
  final String id;
  final String tenantId;

  // Type & Number
  final String
  certificateType; // 'cp12', 'service', 'breakdown', 'warning', 'eicr', 'meiwc', 'pat', 'risk'
  final String certificateNumber; // e.g., "DD-CP12-2026-00001"

  // Status
  final String status; // 'draft', 'awaiting_customer_signature', 'completed'
  final String? completionScenario; // 'both_on_site' or 'customer_remote'

  // Relations
  final String? jobId;
  final String? customerId;
  final String engineerId;

  // Customer snapshot
  final String customerName;
  final String customerAddress;
  final String customerPostcode;
  final String customerPhone;
  final String customerEmail;

  // Engineer snapshot
  final String engineerName;
  final String engineerRegNumber;
  final String engineerEmail;
  final String gasSafeNumber;

  // Dynamic form data (type-specific fields)
  final Map<String, dynamic> formData;

  // Repeaters
  final List<Map<String, dynamic>> appliances;
  final List<Map<String, dynamic>> hazards;
  final List<Map<String, dynamic>> serviceChecks;
  final List<Map<String, dynamic>> safetyChecks;
  final List<Map<String, dynamic>> circuits;
  final List<Map<String, dynamic>> distributionBoards;

  // Dates
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;
  final String inspectionDate;
  final String nextInspectionDate;

  // Signatures
  final CertificateSignature? engineerSignature;
  final CertificateSignature? customerSignature;

  // PDF
  final String? pdfUrl;
  final bool pdfGenerated;

  // Email
  final bool emailSent;
  final DateTime? emailSentAt;

  CertificateRequest({
    required this.id,
    required this.tenantId,
    required this.certificateType,
    required this.certificateNumber,
    required this.status,
    this.completionScenario,
    this.jobId,
    this.customerId,
    required this.engineerId,
    required this.customerName,
    required this.customerAddress,
    required this.customerPostcode,
    required this.customerPhone,
    required this.customerEmail,
    required this.engineerName,
    required this.engineerRegNumber,
    required this.engineerEmail,
    required this.gasSafeNumber,
    required this.formData,
    required this.appliances,
    this.hazards = const [],
    this.serviceChecks = const [],
    this.safetyChecks = const [],
    this.circuits = const [],
    this.distributionBoards = const [],
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
    required this.inspectionDate,
    required this.nextInspectionDate,
    this.engineerSignature,
    this.customerSignature,
    this.pdfUrl,
    this.pdfGenerated = false,
    this.emailSent = false,
    this.emailSentAt,
  });

  factory CertificateRequest.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // Safe Timestamp → DateTime converter.
    DateTime safeTimestamp(dynamic value, [DateTime? fallback]) {
      if (value is Timestamp) return value.toDate();
      return fallback ?? DateTime.now();
    }

    // Parse signatures
    CertificateSignature? engineerSig;
    CertificateSignature? customerSig;
    if (data['signatures'] != null) {
      final sigs = data['signatures'] as Map<String, dynamic>;
      if (sigs['engineer'] != null) {
        engineerSig = CertificateSignature.fromMap(
          sigs['engineer'] as Map<String, dynamic>,
        );
      }
      if (sigs['customer'] != null) {
        customerSig = CertificateSignature.fromMap(
          sigs['customer'] as Map<String, dynamic>,
        );
      }
    }

    // Helper to parse lists of maps
    List<Map<String, dynamic>> parseList(String key) {
      final list = <Map<String, dynamic>>[];
      if (data[key] != null && data[key] is List) {
        for (final item in (data[key] as List<dynamic>)) {
          if (item is Map) {
            list.add(Map<String, dynamic>.from(item));
          }
        }
      }
      return list;
    }

    return CertificateRequest(
      id: doc.id,
      tenantId: data['tenantId'] ?? '',
      certificateType: data['certificateType'] ?? '',
      certificateNumber: data['certificateNumber'] ?? '',
      status: data['status'] ?? CertificateStatus.draft,
      completionScenario: data['completionScenario'],
      jobId: data['jobId'],
      customerId: data['customerId'],
      engineerId: data['engineerId'] ?? '',
      customerName: data['customerName'] ?? '',
      customerAddress: data['customerAddress'] ?? '',
      customerPostcode: data['customerPostcode'] ?? '',
      customerPhone: data['customerPhone'] ?? '',
      customerEmail: data['customerEmail'] ?? '',
      engineerName: data['engineerName'] ?? '',
      engineerRegNumber: data['engineerRegNumber'] ?? '',
      engineerEmail: data['engineerEmail'] ?? '',
      gasSafeNumber: data['gasSafeNumber'] ?? '',
      formData: data['formData'] != null
          ? Map<String, dynamic>.from(data['formData'] as Map)
          : {},
      appliances: parseList('appliances'),
      hazards: parseList('hazards'),
      serviceChecks: parseList('serviceChecks'),
      safetyChecks: parseList('safetyChecks'),
      circuits: parseList('circuits'),
      distributionBoards: parseList('distributionBoards'),
      createdAt: safeTimestamp(data['createdAt']),
      updatedAt: safeTimestamp(data['updatedAt']),
      completedAt: data['completedAt'] is Timestamp
          ? (data['completedAt'] as Timestamp).toDate()
          : null,
      inspectionDate: data['inspectionDate'] ?? '',
      nextInspectionDate: data['nextInspectionDate'] ?? '',
      engineerSignature: engineerSig,
      customerSignature: customerSig,
      pdfUrl: data['pdfUrl'],
      pdfGenerated: data['pdfGenerated'] ?? false,
      emailSent: data['emailSent'] ?? false,
      emailSentAt: data['emailSentAt'] is Timestamp
          ? (data['emailSentAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'tenantId': tenantId,
      'certificateType': certificateType,
      'certificateNumber': certificateNumber,
      'status': status,
      'completionScenario': completionScenario,
      'jobId': jobId,
      'customerId': customerId,
      'engineerId': engineerId,
      'customerName': customerName,
      'customerAddress': customerAddress,
      'customerPostcode': customerPostcode,
      'customerPhone': customerPhone,
      'customerEmail': customerEmail,
      'engineerName': engineerName,
      'engineerRegNumber': engineerRegNumber,
      'engineerEmail': engineerEmail,
      'gasSafeNumber': gasSafeNumber,
      'formData': formData,
      'appliances': appliances,
      'hazards': hazards,
      'serviceChecks': serviceChecks,
      'safetyChecks': safetyChecks,
      'circuits': circuits,
      'distributionBoards': distributionBoards,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      if (completedAt != null)
        'completedAt': Timestamp.fromDate(completedAt!),
      'inspectionDate': inspectionDate,
      'nextInspectionDate': nextInspectionDate,
      'signatures': {
        'engineer': engineerSignature?.toMap(),
        'customer': customerSignature?.toMap(),
      },
      'pdfUrl': pdfUrl,
      'pdfGenerated': pdfGenerated,
      'emailSent': emailSent,
      'emailSentAt': emailSentAt != null
          ? Timestamp.fromDate(emailSentAt!)
          : null,
    };
  }

  /// Check if engineer has signed
  bool get isEngineerSigned => engineerSignature?.signature != null;

  /// Check if customer has signed
  bool get isCustomerSigned => customerSignature?.signature != null;

  /// Human-readable certificate type name
  String get typeName {
    switch (certificateType.toLowerCase()) {
      case 'cp12':
        return 'CP12 Gas Safety';
      case 'service':
        return 'Gas Service Record';
      case 'breakdown':
        return 'Gas Breakdown Report';
      case 'warning':
        return 'Gas Warning Notice';
      case 'eicr':
        return 'EICR';
      case 'eic':
        return 'EIC';
      case 'meiwc':
        return 'MEIWC';
      case 'pat':
        return 'PAT Testing';
      case 'risk':
        return 'Risk Assessment';
      default:
        return certificateType.toUpperCase();
    }
  }
}
