import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/model/certificate_request_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class CertificatePdfResult {
  final File file;
  final Uint8List bytes;
  final String? downloadUrl;

  const CertificatePdfResult({
    required this.file,
    required this.bytes,
    this.downloadUrl,
  });
}

class CertificatePdfService {
  static const PdfColor primaryBlue = PdfColor.fromInt(0xFF1E5DE7);
  static const PdfColor darkText = PdfColor.fromInt(0xFF111827);
  static const PdfColor secondaryText = PdfColor.fromInt(0xFF4B5563);
  static const PdfColor lightBg = PdfColor.fromInt(0xFFF9FAFB);
  static const PdfColor borderColor = PdfColor.fromInt(0xFFE5E7EB);
  static const PdfColor accentRed = PdfColor.fromInt(0xFFDC2626);
  static const PdfColor accentAmber = PdfColor.fromInt(0xFFD97706);
  static const PdfColor accentGreen = PdfColor.fromInt(0xFF059669);

  /// Sanitize text to remove/replace unicode characters not supported by standard PDF fonts
  static String _clean(dynamic text) {
    if (text == null) return '';
    return text
        .toString()
        .replaceAll('\u2019', "'") // ’ right single quote
        .replaceAll('\u2018', "'") // ‘ left single quote
        .replaceAll('\u201C', '"') // “ left double quote
        .replaceAll('\u201D', '"') // ” right double quote
        .replaceAll('\u2013', '-') // – en dash
        .replaceAll('\u2014', '-') // — em dash
        .replaceAll('\u2026', '...') // … ellipsis
        .replaceAll('\u2022', '-') // • bullet
        .replaceAll('\u00A0', ' ') // non-breaking space
        .replaceAll('‘', "'")
        .replaceAll('’', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('–', '-')
        .replaceAll('—', '-')
        .replaceAll('…', '...')
        .replaceAll('•', '-');
  }

  /// Generates the PDF, writes to local temp file, attempts Firebase Storage upload,
  /// and updates the Firestore document with the download URL.
  static Future<CertificatePdfResult> generateCertificatePdf(
    CertificateRequest cert, {
    Map<String, dynamic>? tenantInfo,
  }) async {
    // 1. Fetch tenant info if not provided
    Map<String, dynamic> tenant = tenantInfo ?? {};
    if (tenant.isEmpty) {
      final tenantId = cert.tenantId.isNotEmpty
          ? cert.tenantId
          : (AppPreferences.getTenantId() ?? '');
      if (tenantId.isNotEmpty) {
        try {
          final doc = await FirebaseFirestore.instance
              .collection('tenants')
              .doc(tenantId)
              .get();
          if (doc.exists && doc.data() != null) {
            tenant = doc.data()!;
          }
        } catch (e) {
          debugPrint("Failed to fetch tenant for certificate: $e");
        }
      }
    }

    // 2. Load Outfit font to support full Unicode character set
    pw.Font? ttfRegular;
    pw.Font? ttfBold;
    try {
      final regData = await rootBundle.load('assets/fonts/Outfit-Regular.ttf');
      ttfRegular = pw.Font.ttf(regData);
      final boldData = await rootBundle.load('assets/fonts/Outfit-Bold.ttf');
      ttfBold = pw.Font.ttf(boldData);
    } catch (e) {
      debugPrint("Error loading Outfit font: $e");
    }

    final pdfTheme = (ttfRegular != null && ttfBold != null)
        ? pw.ThemeData.withFont(
            base: ttfRegular,
            bold: ttfBold,
          )
        : pw.ThemeData();

    // 3. Load DayDone logo or business logo
    pw.MemoryImage? logoImage;
    try {
      final logoBytes = await rootBundle.load('assets/images/Logo.png');
      logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());
    } catch (e) {
      debugPrint("Failed to load local logo: $e");
    }

    pw.MemoryImage? businessLogo;
    final String? businessLogoUrl = tenant['logoUrl']?.toString();
    if (businessLogoUrl != null && businessLogoUrl.isNotEmpty) {
      try {
        final res = await http
            .get(Uri.parse(businessLogoUrl))
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          businessLogo = pw.MemoryImage(res.bodyBytes);
        }
      } catch (_) {}
    }

    // 4. Load Signatures
    pw.MemoryImage? engineerSigImage =
        await _loadSignature(cert.engineerSignature?.signature);
    pw.MemoryImage? customerSigImage =
        await _loadSignature(cert.customerSignature?.signature);

    // 5. Build Document
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        theme: pdfTheme,
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (context) => _buildFooter(context, cert),
        build: (context) => [
          _buildHeader(cert, tenant, logoImage, businessLogo),
          pw.SizedBox(height: 14),
          _buildCustomerAndEngineerBoxes(cert, tenant),
          pw.SizedBox(height: 14),
          if (cert.certificateType.toLowerCase() == 'warning' ||
              cert.formData.containsKey('defectClassification')) ...[
            _buildWarningNoticeSection(cert),
            pw.SizedBox(height: 14),
          ],
          if (cert.appliances.isNotEmpty) ...[
            _buildAppliancesSection(cert),
            pw.SizedBox(height: 14),
          ],
          _buildFormDataSection(cert),
          pw.SizedBox(height: 14),
          if (cert.hazards.isNotEmpty) ...[
            _buildHazardsSection(cert),
            pw.SizedBox(height: 14),
          ],
          _buildSignaturesSection(
            cert,
            engineerSigImage,
            customerSigImage,
          ),
        ],
      ),
    );

    final Uint8List bytes = await pdf.save();

    // 6. Save to local temporary file
    final tempDir = await getTemporaryDirectory();
    final cleanCertNum =
        _clean(cert.certificateNumber).replaceAll(RegExp(r'[^\w\-]'), '_');
    final fileName = '$cleanCertNum.pdf';
    final file = File('${tempDir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);

    // 7. Try Firebase Storage upload
    String? downloadUrl;
    try {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('certificates/${cert.id}.pdf');
      final uploadTask = await storageRef.putData(
        bytes,
        SettableMetadata(contentType: 'application/pdf'),
      );
      downloadUrl = await uploadTask.ref.getDownloadURL();

      // Update Firestore document
      await FirebaseFirestore.instance
          .collection('certificates')
          .doc(cert.id)
          .update({
        'pdfUrl': downloadUrl,
        'pdfGenerated': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (storageError) {
      debugPrint("Storage upload skipped or failed: $storageError");
    }

    return CertificatePdfResult(
      file: file,
      bytes: bytes,
      downloadUrl: downloadUrl,
    );
  }

  // ─── Signature loader ────────────────────────────────────────────────────────
  static Future<pw.MemoryImage?> _loadSignature(String? sig) async {
    if (sig == null || sig.isEmpty) return null;
    try {
      if (sig.startsWith('http://') || sig.startsWith('https://')) {
        final res =
            await http.get(Uri.parse(sig)).timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          return pw.MemoryImage(res.bodyBytes);
        }
        return null;
      }
      String clean = sig;
      if (clean.contains(',')) {
        clean = clean.split(',').last;
      }
      final decoded = base64Decode(clean.trim());
      return pw.MemoryImage(decoded);
    } catch (e) {
      debugPrint("Error loading signature: $e");
      return null;
    }
  }

  // ─── Header ──────────────────────────────────────────────────────────────────
  static pw.Widget _buildHeader(
    CertificateRequest cert,
    Map<String, dynamic> tenant,
    pw.MemoryImage? dayDoneLogo,
    pw.MemoryImage? businessLogo,
  ) {
    final businessName = _clean(
      tenant['businessName']?.toString() ?? 'DayDone Services',
    );
    final businessEmail = _clean(tenant['email']?.toString() ?? '');
    final businessPhone = _clean(
      tenant['phoneNumber']?.toString() ?? tenant['phone']?.toString() ?? '',
    );
    final gasSafe = _clean(
      cert.gasSafeNumber.isNotEmpty
          ? cert.gasSafeNumber
          : (tenant['gasSafeNumber']?.toString() ?? ''),
    );

    String addressStr = '';
    final rawAddr = tenant['address'];
    if (rawAddr is Map) {
      final parts = [
        rawAddr['street']?.toString(),
        rawAddr['city']?.toString(),
        rawAddr['zipCode']?.toString(),
      ].where((p) => p != null && p.isNotEmpty).map(_clean).toList();
      addressStr = parts.join(', ');
    } else if (rawAddr is String) {
      addressStr = _clean(rawAddr);
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: lightBg,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
        border: pw.Border.all(color: borderColor, width: 1),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Logo & Business details
          pw.Expanded(
            flex: 3,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  children: [
                    if (businessLogo != null)
                      pw.Container(
                        height: 32,
                        width: 70,
                        margin: const pw.EdgeInsets.only(right: 8),
                        child: pw.Image(businessLogo, fit: pw.BoxFit.contain),
                      )
                    else if (dayDoneLogo != null)
                      pw.Container(
                        height: 28,
                        width: 28,
                        margin: const pw.EdgeInsets.only(right: 8),
                        child: pw.Image(dayDoneLogo, fit: pw.BoxFit.contain),
                      ),
                    pw.Expanded(
                      child: pw.Text(
                        businessName,
                        style: pw.TextStyle(
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                          color: darkText,
                        ),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 4),
                if (addressStr.isNotEmpty)
                  pw.Text(
                    addressStr,
                    style: const pw.TextStyle(fontSize: 8, color: secondaryText),
                  ),
                if (businessPhone.isNotEmpty || businessEmail.isNotEmpty)
                  pw.Text(
                    [businessPhone, businessEmail]
                        .where((s) => s.isNotEmpty)
                        .join(' | '),
                    style: const pw.TextStyle(fontSize: 8, color: secondaryText),
                  ),
                if (gasSafe.isNotEmpty)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 2),
                    child: pw.Text(
                      'Gas Safe Reg: $gasSafe',
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        color: primaryBlue,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          pw.SizedBox(width: 16),
          // Certificate Title & Meta
          pw.Expanded(
            flex: 3,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  _clean(_getCertificateTitle(cert)),
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: primaryBlue,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'Cert No: ${_clean(cert.certificateNumber)}',
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: darkText,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Inspection Date: ${_clean(cert.inspectionDate.isNotEmpty ? cert.inspectionDate : "-")}',
                  style: const pw.TextStyle(fontSize: 8, color: secondaryText),
                ),
                if (cert.nextInspectionDate.isNotEmpty &&
                    cert.nextInspectionDate != cert.inspectionDate)
                  pw.Text(
                    'Next Due: ${_clean(cert.nextInspectionDate)}',
                    style: const pw.TextStyle(fontSize: 8, color: secondaryText),
                  ),
                pw.SizedBox(height: 3),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: pw.BoxDecoration(
                    color: cert.status == 'completed'
                        ? accentGreen
                        : primaryBlue,
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(10),
                    ),
                  ),
                  child: pw.Text(
                    _clean(cert.status.toUpperCase().replaceAll('_', ' ')),
                    style: pw.TextStyle(
                      fontSize: 7,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Customer & Engineer Boxes ───────────────────────────────────────────────
  static pw.Widget _buildCustomerAndEngineerBoxes(
    CertificateRequest cert,
    Map<String, dynamic> tenant,
  ) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Customer / Site details
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: borderColor, width: 1),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'CUSTOMER & SITE DETAILS',
                  style: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                    color: primaryBlue,
                  ),
                ),
                pw.SizedBox(height: 6),
                _buildInfoLine(
                  'Name',
                  _clean(cert.customerName.isNotEmpty ? cert.customerName : '-'),
                ),
                _buildInfoLine(
                  'Address',
                  _clean(
                      cert.customerAddress.isNotEmpty ? cert.customerAddress : '-'),
                ),
                if (cert.customerPostcode.isNotEmpty)
                  _buildInfoLine('Postcode', _clean(cert.customerPostcode)),
                if (cert.customerPhone.isNotEmpty)
                  _buildInfoLine('Phone', _clean(cert.customerPhone)),
                if (cert.customerEmail.isNotEmpty)
                  _buildInfoLine('Email', _clean(cert.customerEmail)),
              ],
            ),
          ),
        ),
        pw.SizedBox(width: 10),
        // Engineer details
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: borderColor, width: 1),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'ENGINEER DETAILS',
                  style: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                    color: primaryBlue,
                  ),
                ),
                pw.SizedBox(height: 6),
                _buildInfoLine(
                  'Engineer',
                  _clean(cert.engineerName.isNotEmpty ? cert.engineerName : '-'),
                ),
                if (cert.engineerRegNumber.isNotEmpty)
                  _buildInfoLine('ID / Reg No', _clean(cert.engineerRegNumber)),
                if (cert.gasSafeNumber.isNotEmpty)
                  _buildInfoLine('Gas Safe No', _clean(cert.gasSafeNumber)),
                if (cert.engineerEmail.isNotEmpty)
                  _buildInfoLine('Email', _clean(cert.engineerEmail)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── Warning / Defect Notice Special Section ─────────────────────────────────
  static pw.Widget _buildWarningNoticeSection(CertificateRequest cert) {
    final form = cert.formData;
    final classification = (form['defectClassification'] ?? 'id').toString();
    final description = _clean(form['defectDescription'] ?? '');
    final regulation = _clean(form['regulationBreached'] ?? '');
    final isolated = form['applianceIsolated'];
    final gasSupplyDisconnected = form['gasSupplyDisconnected'];
    final warningLabels = form['warningLabelsApplied'];
    final customerInformed = form['customerInformed'];
    final refusal = form['customerRefusedDisconnection'];
    final refusalDetails = _clean(form['customerRefusalDetails'] ?? '');

    PdfColor badgeColor = accentRed;
    String badgeText = 'IMMEDIATELY DANGEROUS (ID)';
    if (classification == 'ar') {
      badgeColor = accentAmber;
      badgeText = 'AT RISK (AR)';
    } else if (classification == 'ncs') {
      badgeColor = primaryBlue;
      badgeText = 'NOT TO CURRENT STANDARDS (NCS)';
    } else if (classification == 'safe') {
      badgeColor = accentGreen;
      badgeText = 'APPLIANCE SAFE';
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: lightBg,
        border: pw.Border.all(color: badgeColor, width: 1.5),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'DEFECT CLASSIFICATION & NOTICE',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: darkText,
                ),
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: pw.BoxDecoration(
                  color: badgeColor,
                  borderRadius: const pw.BorderRadius.all(
                    pw.Radius.circular(4),
                  ),
                ),
                child: pw.Text(
                  badgeText,
                  style: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          if (description.isNotEmpty) ...[
            pw.Text(
              'Description of Defect / Hazard:',
              style: pw.TextStyle(
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
                color: darkText,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              description,
              style: const pw.TextStyle(fontSize: 8, color: secondaryText),
            ),
            pw.SizedBox(height: 6),
          ],
          if (regulation.isNotEmpty) ...[
            _buildInfoLine('Regulation Breached', regulation),
            pw.SizedBox(height: 6),
          ],
          pw.Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              _buildCheckItem('Appliance Isolated', isolated),
              _buildCheckItem(
                'Gas Supply Disconnected',
                gasSupplyDisconnected,
              ),
              _buildCheckItem('Warning Labels Applied', warningLabels),
              _buildCheckItem('Customer Informed', customerInformed),
            ],
          ),
          if (refusal == true) ...[
            pw.SizedBox(height: 6),
            pw.Container(
              padding: const pw.EdgeInsets.all(6),
              color: PdfColor.fromInt(0xFFFEE2E2),
              child: pw.Text(
                'Customer Refused Disconnection: ${refusalDetails.isNotEmpty ? refusalDetails : "Yes"}',
                style: pw.TextStyle(
                  fontSize: 7.5,
                  fontWeight: pw.FontWeight.bold,
                  color: accentRed,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─── Appliances Table ────────────────────────────────────────────────────────
  static pw.Widget _buildAppliancesSection(CertificateRequest cert) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'APPLIANCE DETAILS & INSPECTIONS',
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: primaryBlue,
          ),
        ),
        pw.SizedBox(height: 6),
        pw.Table(
          border: pw.TableBorder.all(color: borderColor, width: 0.5),
          columnWidths: {
            0: const pw.FlexColumnWidth(0.6),
            1: const pw.FlexColumnWidth(2),
            2: const pw.FlexColumnWidth(1.6),
            3: const pw.FlexColumnWidth(1.6),
            4: const pw.FlexColumnWidth(1.2),
            5: const pw.FlexColumnWidth(1.2),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: lightBg),
              children: [
                _tableHeader('#'),
                _tableHeader('Type / Make'),
                _tableHeader('Location'),
                _tableHeader('Operating Press.'),
                _tableHeader('Safety Devices'),
                _tableHeader('Safe to Use'),
              ],
            ),
            ...cert.appliances.asMap().entries.map((entry) {
              final idx = entry.key + 1;
              final app = entry.value;
              final type = _clean(
                app['equipmentType'] ??
                    app['type'] ??
                    app['applianceType'] ??
                    '-',
              );
              final make = _clean(
                app['make'] ??
                    app['manufacturer'] ??
                    (app['assetNumber'] != null &&
                            app['assetNumber'].toString().isNotEmpty
                        ? 'Asset: ${app['assetNumber']}'
                        : ''),
              );
              final location = _clean(app['location'] ?? '-');
              final press = _clean(
                app['operatingPressure']?.toString() ??
                    (app['testResult'] != null &&
                            app['testResult'].toString().isNotEmpty
                        ? 'Result: ${app['testResult']}'
                        : '-'),
              );
              final safety = _clean(
                _formatBool(
                  app['safetyDevicesCorrect'] ??
                      (app['testResult']?.toString().toLowerCase() == 'pass'),
                ),
              );
              final safe = _clean(
                _formatBool(
                  app['safeToUse'] ??
                      app['applianceSafe'] ??
                      app['applianceSafeToUse'] ??
                      (app['testResult']?.toString().toLowerCase() == 'pass'),
                ),
              );

              return pw.TableRow(
                children: [
                  _tableCell('$idx', alignCenter: true),
                  _tableCell(make.isNotEmpty ? '$type ($make)' : type),
                  _tableCell(location),
                  _tableCell(press),
                  _tableCell(safety, alignCenter: true),
                  _tableCell(
                    safe,
                    alignCenter: true,
                    isHighlight: safe.toLowerCase() == 'yes',
                  ),
                ],
              );
            }),
          ],
        ),
      ],
    );
  }

  // ─── Form Data Section ───────────────────────────────────────────────────────
  static pw.Widget _buildFormDataSection(CertificateRequest cert) {
    final form = cert.formData;
    if (form.isEmpty) return pw.SizedBox.shrink();

    // Filter out internal and already presented keys
    final excluded = {
      'defectClassification',
      'defectDescription',
      'regulationBreached',
      'applianceIsolated',
      'gasSupplyDisconnected',
      'warningLabelsApplied',
      'customerInformed',
      'customerRefusedDisconnection',
      'customerRefusalDetails',
      'customerName',
      'customerAddress',
      'customerPhone',
      'customerEmail',
    };

    final displayEntries = form.entries
        .where((e) =>
            !excluded.contains(e.key) &&
            e.value != null &&
            e.value.toString().trim().isNotEmpty)
        .toList();

    if (displayEntries.isEmpty) return pw.SizedBox.shrink();

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: borderColor, width: 1),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'ADDITIONAL INSPECTION & SYSTEM DETAILS',
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: primaryBlue,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Wrap(
            spacing: 20,
            runSpacing: 4,
            children: displayEntries.map((e) {
              return pw.SizedBox(
                width: 240,
                child: _buildInfoLine(
                  _clean(_formatKey(e.key)),
                  _clean(_formatValue(e.value)),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ─── Hazards Section ─────────────────────────────────────────────────────────
  static pw.Widget _buildHazardsSection(CertificateRequest cert) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'IDENTIFIED HAZARDS',
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: accentRed,
          ),
        ),
        pw.SizedBox(height: 4),
        ...cert.hazards.map((h) {
          final desc = _clean(
            h['description'] ?? h['defect'] ?? 'Hazard identified',
          );
          final action = _clean(h['action'] ?? h['remedialAction'] ?? '');
          return pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 3),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('- ',
                    style: pw.TextStyle(fontSize: 8, color: accentRed)),
                pw.Expanded(
                  child: pw.Text(
                    action.isNotEmpty ? '$desc - Action: $action' : desc,
                    style:
                        const pw.TextStyle(fontSize: 8, color: secondaryText),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ─── Signatures Section ──────────────────────────────────────────────────────
  static pw.Widget _buildSignaturesSection(
    CertificateRequest cert,
    pw.MemoryImage? engSig,
    pw.MemoryImage? custSig,
  ) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Engineer Signature
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: borderColor, width: 1),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  "ENGINEER'S DECLARATION",
                  style: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                    color: primaryBlue,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'I certify that the inspection and testing recorded here was conducted in accordance with all applicable standards.',
                  style: const pw.TextStyle(fontSize: 6.5, color: secondaryText),
                ),
                pw.SizedBox(height: 6),
                pw.Container(
                  height: 40,
                  width: double.infinity,
                  alignment: pw.Alignment.centerLeft,
                  child: engSig != null
                      ? pw.Image(engSig, fit: pw.BoxFit.contain)
                      : pw.Text(
                          '[Electronically Signed]',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontStyle: pw.FontStyle.italic,
                            color: secondaryText,
                          ),
                        ),
                ),
                pw.Divider(color: borderColor, thickness: 0.5),
                _buildInfoLine(
                  'Name',
                  _clean(
                    cert.engineerSignature?.name.isNotEmpty == true
                        ? cert.engineerSignature!.name
                        : cert.engineerName,
                  ),
                ),
                _buildInfoLine(
                  'Date',
                  _clean(
                    cert.engineerSignature?.date.isNotEmpty == true
                        ? cert.engineerSignature!.date
                        : cert.inspectionDate,
                  ),
                ),
              ],
            ),
          ),
        ),
        pw.SizedBox(width: 10),
        // Customer Signature
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: borderColor, width: 1),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  "CUSTOMER'S ACKNOWLEDGEMENT",
                  style: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                    color: primaryBlue,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'I acknowledge receipt of this certificate and note any identified defects and advice given.',
                  style: const pw.TextStyle(fontSize: 6.5, color: secondaryText),
                ),
                pw.SizedBox(height: 6),
                pw.Container(
                  height: 40,
                  width: double.infinity,
                  alignment: pw.Alignment.centerLeft,
                  child: custSig != null
                      ? pw.Image(custSig, fit: pw.BoxFit.contain)
                      : pw.Text(
                          cert.isCustomerSigned
                              ? '[Electronically Signed]'
                              : '[Pending Signature]',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontStyle: pw.FontStyle.italic,
                            color: secondaryText,
                          ),
                        ),
                ),
                pw.Divider(color: borderColor, thickness: 0.5),
                _buildInfoLine(
                  'Name',
                  _clean(
                    cert.customerSignature?.name.isNotEmpty == true
                        ? cert.customerSignature!.name
                        : cert.customerName,
                  ),
                ),
                _buildInfoLine(
                  'Date',
                  _clean(
                    cert.customerSignature?.date.isNotEmpty == true
                        ? cert.customerSignature!.date
                        : cert.inspectionDate,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── Footer ──────────────────────────────────────────────────────────────────
  static pw.Widget _buildFooter(pw.Context context, CertificateRequest cert) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 8),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: borderColor, width: 0.5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Powered by DayDone  |  daydone.co.uk',
            style: const pw.TextStyle(fontSize: 7, color: secondaryText),
          ),
          pw.Text(
            'Certificate Ref: ${_clean(cert.certificateNumber)}',
            style: const pw.TextStyle(fontSize: 7, color: secondaryText),
          ),
          pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 7, color: secondaryText),
          ),
        ],
      ),
    );
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────────
  static pw.Widget _buildInfoLine(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 75,
            child: pw.Text(
              '${_clean(label)}:',
              style: pw.TextStyle(
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
                color: darkText,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              _clean(value),
              style: const pw.TextStyle(fontSize: 8, color: secondaryText),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildCheckItem(String label, dynamic value) {
    final bool isChecked = value == true || value == 'yes' || value == 'true';
    return pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        pw.Container(
          width: 9,
          height: 9,
          margin: const pw.EdgeInsets.only(right: 4),
          decoration: pw.BoxDecoration(
            color: isChecked ? primaryBlue : PdfColors.white,
            border: pw.Border.all(color: primaryBlue, width: 1),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(2)),
          ),
          alignment: pw.Alignment.center,
          child: isChecked
              ? pw.Text(
                  'v',
                  style: pw.TextStyle(
                    fontSize: 7,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                )
              : null,
        ),
        pw.Text(
          _clean(label),
          style: const pw.TextStyle(fontSize: 7.5, color: darkText),
        ),
      ],
    );
  }

  static pw.Widget _tableHeader(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: pw.Text(
        _clean(text),
        style: pw.TextStyle(
          fontSize: 7.5,
          fontWeight: pw.FontWeight.bold,
          color: darkText,
        ),
      ),
    );
  }

  static pw.Widget _tableCell(
    String text, {
    bool alignCenter = false,
    bool isHighlight = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: pw.Text(
        _clean(text),
        textAlign: alignCenter ? pw.TextAlign.center : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 7.5,
          color: isHighlight ? accentGreen : secondaryText,
          fontWeight: isHighlight ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static String _formatBool(dynamic val) {
    if (val == null) return '-';
    if (val == true || val == 'yes' || val == 'true') return 'Yes';
    if (val == false || val == 'no' || val == 'false') return 'No';
    return val.toString();
  }

  static String _formatValue(dynamic val) {
    if (val == null) return '-';
    if (val is bool) return val ? 'Yes' : 'No';
    if (val is List) return val.map((v) => _clean(v.toString())).join(', ');
    return val.toString();
  }

  static String _formatKey(String key) {
    // Convert camelCase to title words
    final result = key.replaceAllMapped(
      RegExp(r'([A-Z])'),
      (match) => ' ${match.group(0)}',
    );
    return result.substring(0, 1).toUpperCase() + result.substring(1).trim();
  }

  static String _getCertificateTitle(CertificateRequest cert) {
    switch (cert.certificateType.toLowerCase()) {
      case 'warning':
        return 'GAS WARNING / DEFECT NOTICE';
      case 'cp12':
        return 'LANDLORD GAS SAFETY RECORD (CP12)';
      case 'service':
        return 'GAS SERVICE & MAINTENANCE RECORD';
      case 'breakdown':
        return 'GAS BREAKDOWN & SERVICE REPORT';
      case 'eicr':
        return 'ELECTRICAL INSTALLATION CONDITION REPORT';
      case 'eic':
        return 'ELECTRICAL INSTALLATION CERTIFICATE';
      case 'meiwc':
        return 'MINOR ELECTRICAL INSTALLATION WORKS';
      case 'pat':
        return 'PORTABLE APPLIANCE TESTING (PAT)';
      case 'risk':
        return 'LEGIONELLA RISK ASSESSMENT';
      case 'wastetransfer':
        return 'DUTY OF CARE: WASTE TRANSFER NOTE';
      default:
        return '${cert.certificateType.toUpperCase()} CERTIFICATE';
    }
  }
}
