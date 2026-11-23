import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../configure/custom_snackbar.dart';
import '../../../model/certificate_request_model.dart';
import 'certificate_controller.dart';

class SignatureemployeController extends GetxController {
  late String certificateId;
  String? engineerSignatureBase64;
  var sendEmailToCustomer = true.obs;

  @override
  void onInit() {
    super.onInit();
    certificateId = Get.arguments as String;
  }

  // After engineer signs, proceed to customer signature
  Future<void> finalizeWithEngineerSignature(String engineerSigBase64) async {
    engineerSignatureBase64 = engineerSigBase64;
    final certController = Get.find<CertificateController>();

    final cert = certController.certificateRequests.firstWhereOrNull(
      (c) => c.id == certificateId,
    );

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final engSigClean = engineerSigBase64.startsWith('data:')
        ? engineerSigBase64
        : 'data:image/png;base64,$engineerSigBase64';

    final engSigMap = {
      'signature': engSigClean,
      'name': cert?.engineerName.isNotEmpty == true
          ? cert!.engineerName
          : (certController.engineerName.value.isNotEmpty
              ? certController.engineerName.value
              : 'Engineer'),
      'date': todayStr,
      'timestamp': FieldValue.serverTimestamp(),
    };

    // Update with engineer signature and set status to awaiting customer
    final updatePayload = certController.buildCertificatePayload(
      status: CertificateStatus.awaitingCustomerSignature,
      signatures: {
        'engineer': engSigMap,
        'customer': null,
      },
    );

    await certController.updateCertificate(certificateId, updatePayload);

    // Navigate to customer signature screen
    Get.offNamed(Routes.customer_signature, arguments: certificateId);
  }

  // After customer signs, finalize the certificate in a SINGLE ATOMIC UPDATE
  Future<void> finalizeWithCustomerSignature(String customerSigBase64) async {
    final certController = Get.find<CertificateController>();

    // Get current certificate data to retrieve the engineer signature already saved
    CertificateRequest? cert = certController.certificateRequests
        .firstWhereOrNull((c) => c.id == certificateId);

    if (cert == null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('certificates')
            .doc(certificateId)
            .get();
        if (doc.exists) {
          cert = CertificateRequest.fromFirestore(doc);
        }
      } catch (e) {
        debugPrint("Error fetching cert fallback: $e");
      }
    }

    if (cert == null) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Could not load certificate data. Please try again.',
        type: SnackType.error,
      );
      return;
    }

    try {
      final engSig = cert.engineerSignature;
      final engSigClean = engSig?.signature ?? engineerSignatureBase64 ?? '';

      // Execute single atomic completion write to eliminate trigger race
      await certController.completeCertificateOnSite(
        certId: certificateId,
        engineerSigBase64: engSigClean,
        customerSigBase64: customerSigBase64,
      );

      // Navigate back to the certificate form screen
      Get.back();

      AppSnackbar().show(
        title: 'Success',
        message: 'Certificate marked as completed',
        type: SnackType.success,
      );

      if (sendEmailToCustomer.value) {
        // Send email after completing the certificate so PDF is generated
        await certController.sendCertificateEmail(certificateId);
      }

      // Redirect to the certificate list page based on role
      final role = AppPreferences.getRole()?.toLowerCase();
      if (role == 'employee') {
        Get.offNamed(Routes.employeeCertificates);
      } else {
        Get.offNamed(Routes.certificates);
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to complete certificate: $e',
        type: SnackType.error,
      );
    }
  }
}
