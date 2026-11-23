import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

// ── Period type enum ──────────────────────────────────────────────────────────
enum PeriodType { weekly, fortnightly, monthly, custom }

// ── Date helpers ──────────────────────────────────────────────────────────────
DateTime _stripTime(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime _getMonday(DateTime date) {
  final d = _stripTime(date);
  final daysToMonday = d.weekday - 1;
  return DateTime(d.year, d.month, d.day - daysToMonday);
}

DateTime _addDays(DateTime date, int days) =>
    _stripTime(date).add(Duration(days: days));

DateTime _monthStart(DateTime date) => DateTime(date.year, date.month, 1);

DateTime _monthEnd(DateTime date) => DateTime(date.year, date.month + 1, 0);

// ── Custom range validation ───────────────────────────────────────────────────
/// Returns an error string, or '' if valid.
String validateCustomRange(DateTime? from, DateTime? to) {
  if (from == null || to == null) return 'Choose both From Date and To Date.';
  final f = _stripTime(from);
  final t = _stripTime(to);
  if (t.isBefore(f)) return 'To Date cannot be before From Date.';
  final days = t.difference(f).inDays + 1;
  if (days > 90) return 'Custom range cannot be more than 90 days.';
  return '';
}

class TimesheetController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ── Observables ───────────────────────────────────────────────────────────
  var employees = <Map<String, dynamic>>[].obs;

  var periodType = PeriodType.weekly.obs;

  /// Anchor date for weekly / fortnightly / monthly period
  var periodStart = _getMonday(DateTime.now()).obs;

  /// Custom range boundaries (nullable)
  var customFrom = Rxn<DateTime>();
  var customTo = Rxn<DateTime>();

  /// { empId: { dayIndex: { 'id': String?, 'hours': double } } }
  var gridData = <String, Map<int, Map<String, dynamic>>>{}.obs;

  var isLoading = false.obs;
  var isSaving = false.obs;
  var isGeneratingPdf = false.obs;
  var includeOwner = false.obs;

  // ── Computed ──────────────────────────────────────────────────────────────

  /// The effective start of the visible date range.
  DateTime get rangeStart {
    switch (periodType.value) {
      case PeriodType.weekly:
        return _stripTime(periodStart.value);
      case PeriodType.fortnightly:
        return _stripTime(periodStart.value);
      case PeriodType.monthly:
        return _monthStart(periodStart.value);
      case PeriodType.custom:
        return customFrom.value != null
            ? _stripTime(customFrom.value!)
            : _stripTime(periodStart.value);
    }
  }

  /// The effective end of the visible date range.
  DateTime get rangeEnd {
    switch (periodType.value) {
      case PeriodType.weekly:
        return _addDays(periodStart.value, 6);
      case PeriodType.fortnightly:
        return _addDays(periodStart.value, 13);
      case PeriodType.monthly:
        return _monthEnd(periodStart.value);
      case PeriodType.custom:
        return customTo.value != null
            ? _stripTime(customTo.value!)
            : _addDays(periodStart.value, 6);
    }
  }

  String get customRangeError =>
      periodType.value == PeriodType.custom
          ? validateCustomRange(customFrom.value, customTo.value)
          : '';

  bool get hasValidRange => customRangeError.isEmpty;

  /// All dates in the current period, in order.
  List<DateTime> get visibleDates {
    if (!hasValidRange) return [];
    final start = rangeStart;
    final end = rangeEnd;
    if (end.isBefore(start)) return [];
    final count = end.difference(start).inDays + 1;
    return List.generate(count, (i) => _addDays(start, i));
  }

  String get periodLabel {
    final fmt = DateFormat('d MMM');
    final fmtYear = DateFormat('d MMM yyyy');
    if (!hasValidRange) return 'Select a valid period';
    return '${fmt.format(rangeStart)}  –  ${fmtYear.format(rangeEnd)}';
  }

  double getTotalHours(String empId) {
    final empData = gridData[empId] ?? {};
    return empData.values.fold(
      0.0,
      (acc, day) => acc + ((day['hours'] ?? 0.0) as double),
    );
  }

  bool isFutureDate(DateTime date) =>
      _stripTime(date).isAfter(_stripTime(DateTime.now()));

  // ── Lifecycle ─────────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    if (AppPreferences.getRole() == 'manager') {
      includeOwner.value = true;
    }
    _load();
  }

  Future<void> _load() async {
    if (!hasValidRange) {
      gridData.value = {};
      return;
    }
    isLoading.value = true;
    await loadEmployees();
    if (employees.isNotEmpty) await loadAllTimeEntries();
    isLoading.value = false;
  }

  // ── Load Employees ────────────────────────────────────────────────────────
  Future<void> loadEmployees() async {
    try {
      final tenantId = AppPreferences.getTenantId();
      if (tenantId == null) return;

      final snapshot = await _firestore
          .collection('users')
          .where('tenantId', isEqualTo: tenantId)
          .where('role', whereIn: ['employee', 'manager'])
          .get();

      final empList = snapshot.docs.map((doc) {
        final data = doc.data();
        return <String, dynamic>{
          'id': doc.id,
          ...data,
          'displayName': data['fullName'] ?? data['name'] ?? 'Unknown',
        };
      }).toList();

      if (includeOwner.value) {
        final user = _auth.currentUser;
        if (user != null) {
          final isOwnerInList = empList.any((e) => e['id'] == user.uid);
          if (!isOwnerInList) {
            final ownerDoc =
                await _firestore.collection('users').doc(user.uid).get();
            if (ownerDoc.exists) {
              final d = ownerDoc.data()!;
              empList.add({
                'id': user.uid,
                ...d,
                'displayName': '${d['fullName'] ?? d['name'] ?? 'Me'} (Owner)',
              });
            }
          }
        }
      }

      empList.sort(
        (a, b) =>
            (a['displayName'] as String).compareTo(b['displayName'] as String),
      );
      employees.value = empList;
    } catch (e) {
      debugPrint('Error loading employees: $e');
    }
  }

  // ── Load Time Entries ─────────────────────────────────────────────────────
  Future<void> loadAllTimeEntries() async {
    try {
      final tenantId = AppPreferences.getTenantId();
      if (tenantId == null) return;

      final dates = visibleDates;
      if (dates.isEmpty) {
        gridData.value = {};
        return;
      }

      final start = rangeStart;
      final endInclusive = rangeEnd
          .add(const Duration(hours: 23, minutes: 59, seconds: 59));

      final snapshot = await _firestore
          .collection('timeEntries')
          .where('tenantId', isEqualTo: tenantId)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endInclusive))
          .get();

      // Build a lookup: date-string → dayIndex
      final dateIndex = <String, int>{};
      for (int i = 0; i < dates.length; i++) {
        dateIndex[DateFormat('yyyy-MM-dd').format(dates[i])] = i;
      }

      // Initialise blank grid
      final newGrid = <String, Map<int, Map<String, dynamic>>>{};
      for (final emp in employees) {
        final empId = emp['id'] as String;
        newGrid[empId] = {
          for (int i = 0; i < dates.length; i++) i: {'id': null, 'hours': 0.0},
        };
      }

      // Fill with Firestore data
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final empId = data['employeeId'] as String?;
        if (empId == null || !newGrid.containsKey(empId)) continue;

        final date = (data['date'] as Timestamp).toDate();
        final key = DateFormat('yyyy-MM-dd').format(date);
        final idx = dateIndex[key];
        if (idx == null) continue;

        newGrid[empId]![idx] = {
          'id': doc.id,
          'hours': (data['hours'] ?? 0.0).toDouble(),
        };
      }

      gridData.value = newGrid;
    } catch (e) {
      debugPrint('Error loading time entries: $e');
    }
  }

  // ── Update Hours Locally ──────────────────────────────────────────────────
  void updateHours(String empId, int dayIndex, String rawValue) {
    final hours = double.tryParse(rawValue) ?? 0.0;
    if (hours < 0 || hours > 24) return;

    final current =
        Map<String, Map<int, Map<String, dynamic>>>.from(gridData);
    final empData = Map<int, Map<String, dynamic>>.from(current[empId] ?? {});
    final dayData = Map<String, dynamic>.from(
      empData[dayIndex] ?? {'id': null, 'hours': 0.0},
    );
    dayData['hours'] = hours;
    empData[dayIndex] = dayData;
    current[empId] = empData;
    gridData.value = current;
  }

  // ── Save All ──────────────────────────────────────────────────────────────
  Future<void> saveAllChanges() async {
    if (!hasValidRange) {
      AppSnackbar().show(
        title: 'Error',
        message: customRangeError.isNotEmpty
            ? customRangeError
            : 'Choose a valid timesheet period before saving.',
        type: SnackType.error,
        position: SnackPosition.BOTTOM,
      );
      return;
    }

    isSaving.value = true;
    try {
      final tenantId = AppPreferences.getTenantId();
      final user = _auth.currentUser;
      if (tenantId == null || user == null) return;

      final dates = visibleDates;
      final batch = _firestore.batch();
      int changesCount = 0;

      for (final emp in employees) {
        final empId = emp['id'] as String;
        final empName = emp['displayName'] as String;
        final empDays = gridData[empId] ?? {};

        for (int dayIndex = 0; dayIndex < dates.length; dayIndex++) {
          final date = dates[dayIndex];
          if (isFutureDate(date)) continue; // never write future dates

          final entry =
              empDays[dayIndex] ?? {'id': null, 'hours': 0.0};
          final hours = (entry['hours'] ?? 0.0) as double;
          final entryId = entry['id'] as String?;

          if (entryId != null) {
            final ref = _firestore.collection('timeEntries').doc(entryId);
            batch.update(ref, {
              'hours': hours,
              'updatedAt': FieldValue.serverTimestamp(),
            });
            changesCount++;
          } else if (hours > 0) {
            final ref = _firestore.collection('timeEntries').doc();
            batch.set(ref, {
              'tenantId': tenantId,
              'employeeId': empId,
              'employeeName': empName,
              'date': Timestamp.fromDate(date),
              'hours': hours,
              'notes': '',
              'createdBy': user.uid,
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            });
            changesCount++;
          }
        }
      }

      if (changesCount > 0) {
        await batch.commit();
        AppSnackbar().show(
          title: 'Saved',
          message: 'Timesheet saved successfully!',
          type: SnackType.success,
          position: SnackPosition.BOTTOM,
        );
        await loadAllTimeEntries();
      } else {
        AppSnackbar().show(
          title: 'No Changes',
          message: 'Nothing to save',
          type: SnackType.info,
          position: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      debugPrint('Error saving timesheet: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to save changes',
        type: SnackType.error,
        position: SnackPosition.BOTTOM,
      );
    } finally {
      isSaving.value = false;
    }
  }

  // ── Period Type Change ────────────────────────────────────────────────────
  Future<void> setPeriodType(PeriodType type) async {
    periodType.value = type;
    if (type == PeriodType.weekly) {
      periodStart.value = _getMonday(DateTime.now());
    } else if (type == PeriodType.monthly) {
      periodStart.value = _monthStart(DateTime.now());
    }
    // For custom, user sets dates via setCustomFrom / setCustomTo
    await _load();
  }

  // ── Period Navigation ─────────────────────────────────────────────────────
  Future<void> navigatePeriod(int direction) async {
    switch (periodType.value) {
      case PeriodType.weekly:
        periodStart.value =
            _addDays(periodStart.value, direction * 7);
        break;
      case PeriodType.fortnightly:
        periodStart.value =
            _addDays(periodStart.value, direction * 14);
        break;
      case PeriodType.monthly:
        final d = periodStart.value;
        periodStart.value =
            DateTime(d.year, d.month + direction, 1);
        break;
      case PeriodType.custom:
        final from = customFrom.value;
        final to = customTo.value;
        if (from == null || to == null || !hasValidRange) return;
        final span = _stripTime(to).difference(_stripTime(from)).inDays + 1;
        customFrom.value = _addDays(from, direction * span);
        customTo.value = _addDays(to, direction * span);
        break;
    }
    await _load();
  }

  // ── Period Start ──────────────────────────────────────────────────────────
  Future<void> setPeriodStart(DateTime date) async {
    periodStart.value = _stripTime(date);
    await _load();
  }

  // ── Custom Range ──────────────────────────────────────────────────────────
  Future<void> setCustomFrom(DateTime? date) async {
    customFrom.value = date != null ? _stripTime(date) : null;
    if (hasValidRange) await _load();
  }

  Future<void> setCustomTo(DateTime? date) async {
    customTo.value = date != null ? _stripTime(date) : null;
    if (hasValidRange) await _load();
  }

  // ── Toggle Include Owner ──────────────────────────────────────────────────
  Future<void> setIncludeOwner(bool value) async {
    includeOwner.value = value;
    await _load();
  }

  // ── Generate PDF Report ───────────────────────────────────────────────────
  Future<void> generatePdfReport() async {
    if (!hasValidRange) {
      AppSnackbar().show(
        title: 'Error',
        message: customRangeError.isNotEmpty
            ? customRangeError
            : 'Choose a valid timesheet period before generating a report.',
        type: SnackType.error,
        position: SnackPosition.BOTTOM,
      );
      return;
    }

    isGeneratingPdf.value = true;
    try {
      final tenantId = AppPreferences.getTenantId();
      if (tenantId == null) return;

      final tenantDoc =
          await _firestore.collection('tenants').doc(tenantId).get();
      final tenantData = tenantDoc.data() ?? {};
      final businessName =
          tenantData['businessName'] as String? ?? 'Timesheet Report';
      final logoUrl = tenantData['logoUrl'] as String?;

      pw.MemoryImage? logoImage;
      if (logoUrl != null && logoUrl.isNotEmpty) {
        try {
          final response = await http.get(Uri.parse(logoUrl));
          if (response.statusCode == 200) {
            logoImage = pw.MemoryImage(response.bodyBytes);
          }
        } catch (e) {
          debugPrint('Could not load business logo: $e');
        }
      }

      final dates = visibleDates;
      final fmt = DateFormat('dd/MM/yyyy');
      final rangeLabel =
          '${fmt.format(rangeStart)} – ${fmt.format(rangeEnd)}';

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          footer: (ctx) => pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.start,
            children: [
              pw.Text(
                'Powered by DayDone  |  daydone.co.uk',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey600,
                ),
              ),
            ],
          ),
          build: (ctx) => [
            // ── Header ──────────────────────────────────────────────────────
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (logoImage != null)
                  pw.Container(
                    height: 40,
                    width: 80,
                    margin: const pw.EdgeInsets.only(right: 12),
                    child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                  ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      businessName,
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Timesheet Report',
                      style: pw.TextStyle(
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Period: $rangeLabel',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Divider(color: PdfColors.grey300),
            pw.SizedBox(height: 12),

            // ── Employee sections ────────────────────────────────────────────
            for (final emp in employees) ...[
              pw.Text(
                'Employee: ${emp['displayName']}',
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Table(
                border: pw.TableBorder(
                  horizontalInside: const pw.BorderSide(
                    color: PdfColors.grey300,
                    width: 0.5,
                  ),
                ),
                columnWidths: {
                  0: const pw.FlexColumnWidth(4),
                  1: const pw.FlexColumnWidth(2),
                },
                children: [
                  pw.TableRow(
                    children: [
                      _cell('Date', bold: true),
                      _cell('Hours', bold: true),
                    ],
                  ),
                  for (int i = 0; i < dates.length; i++) ...[
                    pw.TableRow(
                      children: [
                        _cell(DateFormat('dd MMM yyyy').format(dates[i])),
                        _cell(
                          (gridData[emp['id']]?[i]?['hours'] ?? 0.0)
                              .toString(),
                        ),
                      ],
                    ),
                  ],
                  pw.TableRow(
                    children: [
                      _cell(
                        'Total Hours: ${getTotalHours(emp['id'] as String)}',
                        bold: true,
                      ),
                      _cell(''),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 16),
              pw.Divider(color: PdfColors.grey200),
              pw.SizedBox(height: 8),
            ],
          ],
        ),
      );

      final bytes = await pdf.save();
      final dir = await getApplicationDocumentsDirectory();
      final fileName =
          'Timesheet_${DateFormat('yyyy-MM-dd').format(rangeStart)}_to_${DateFormat('yyyy-MM-dd').format(rangeEnd)}.pdf';
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes);

      await FilePicker.platform.saveFile(
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        bytes: bytes,
      );

      AppSnackbar().show(
        title: 'Report Ready',
        message: 'PDF downloaded successfully!',
        type: SnackType.success,
        position: SnackPosition.BOTTOM,
      );
    } catch (e) {
      debugPrint('Error generating PDF: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to generate report',
        type: SnackType.error,
        position: SnackPosition.BOTTOM,
      );
    } finally {
      isGeneratingPdf.value = false;
    }
  }

  // ── PDF Helper ────────────────────────────────────────────────────────────
  pw.Widget _cell(String text, {bool bold = false, double fontSize = 9}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }
}
