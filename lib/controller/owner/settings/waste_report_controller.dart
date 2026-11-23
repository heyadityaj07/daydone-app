import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;


class WasteReportController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  var isLoading = false.obs;
  var customersWithWasteJobs = <Map<String, dynamic>>[].obs;
  var filteredCustomers = <Map<String, dynamic>>[].obs;
  var searchTerm = ''.obs;

  var selectedCustomer = Rxn<Map<String, dynamic>>();
  var customerJobs = <Map<String, dynamic>>[].obs;
  var isLoadingCustomerJobs = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchCustomersWithWasteJobs();

    // Listen to search term changes
    debounce(
      searchTerm,
      (_) => filterCustomers(),
      time: const Duration(milliseconds: 300),
    );
  }

  Future<void> fetchCustomersWithWasteJobs() async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    isLoading.value = true;
    try {
      // 1. Fetch employee mapping (matches web)
      final employeesSnapshot = await _firestore
          .collection('users')
          .where('tenantId', isEqualTo: tenantId)
          .get();

      final Map<String, String> employeeMap = {};
      for (var doc in employeesSnapshot.docs) {
        final data = doc.data();
        employeeMap[doc.id] =
            data['fullName'] ?? data['name'] ?? 'Unknown Employee';
      }

      // 2. Get all jobs with waste management for this tenant
      final jobsSnapshot = await _firestore
          .collection('jobs')
          .where('tenantId', isEqualTo: tenantId)
          .where('requiresWasteManagement', isEqualTo: true)
          .get();

      // Only include jobs that actually have waste management data filled out (matches web filter)
      final jobs = jobsSnapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data()})
          .where((job) {
            final wm = job['wasteManagement'];
            if (wm == null || wm is! Map || wm.isEmpty) return false;
            // Matches web: job.wasteManagement && Object.keys(job.wasteManagement).length > 0
            // Also ensures at least one field is non-empty
            return wm.values.any(
              (v) => v != null && v.toString().trim().isNotEmpty,
            );
          })
          .toList();

      // Group jobs by customer and get customer details
      final Map<String, Map<String, dynamic>> customerMap = {};

      for (var job in jobs) {
        final customerId = job['customerId'] as String?;
        if (customerId != null && customerId.isNotEmpty) {
          if (!customerMap.containsKey(customerId)) {
            // Get customer details
            final customerDoc = await _firestore
                .collection('customers')
                .doc(customerId)
                .get();
            if (customerDoc.exists) {
              final customerData = customerDoc.data()!;
              customerMap[customerId] = {
                'customerId': customerId,
                'customerName':
                    customerData['fullName'] ??
                    customerData['name'] ??
                    'Unknown',
                'customerAddress': customerData['address'] ?? '',
                'customerPostcode': customerData['postcode'] ?? '',
                'customerEmail': customerData['email'] ?? '',
                'customerPhone': customerData['phone'] ?? '',
                'jobs': [],
              };
            }
          }

          // Add job to customer
          if (customerMap.containsKey(customerId)) {
            final assignedEmployees = (job['assignedEmployees'] as List?) ?? [];
            final employeeNames = assignedEmployees
                .map((empId) => employeeMap[empId.toString()] ?? 'Unknown Employee')
                .toList();

            customerMap[customerId]!['jobs'].add({
              'jobId': job['id'],
              'jobReference':
                  job['jobReference'] ?? job['title'] ?? 'No Reference',
              'jobDate': job['scheduledAt'] ?? job['scheduledDate'],
              'jobTime': job['scheduledTime'],
              'wasteManagement': job['wasteManagement'] ?? {},
              'assignedEmployees': assignedEmployees,
              'assignedEmployeeNames': employeeNames,
              'status': job['status'] ?? 'unknown',
            });
          }
        }
      }

      // Convert to array and sort by customer name
      final customers = customerMap.values.toList();
      customers.sort(
        (a, b) => (a['customerName'] as String).toLowerCase().compareTo(
          (b['customerName'] as String).toLowerCase(),
        ),
      );

      customersWithWasteJobs.value = customers;
      filterCustomers();
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to load waste reports',
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void filterCustomers() {
    if (searchTerm.value.isEmpty) {
      filteredCustomers.value = customersWithWasteJobs;
    } else {
      final term = searchTerm.value.toLowerCase();
      filteredCustomers.value = customersWithWasteJobs.where((customer) {
        final name = (customer['customerName'] as String).toLowerCase();
        final address = (customer['customerAddress'] as String).toLowerCase();
        final postcode = (customer['customerPostcode'] as String).toLowerCase();
        return name.contains(term) ||
            address.contains(term) ||
            postcode.contains(term);
      }).toList();
    }
  }

  void selectCustomer(Map<String, dynamic> customer) {
    selectedCustomer.value = customer;
    final jobs = List<Map<String, dynamic>>.from(customer['jobs']);

    // Sort jobs by date (most recent first)
    jobs.sort((a, b) {
      final dateA = _parseDateTime(a['jobDate'], a['jobTime']);
      final dateB = _parseDateTime(b['jobDate'], b['jobTime']);
      return dateB.compareTo(dateA);
    });

    customerJobs.value = jobs;
  }

  DateTime _parseDateTime(dynamic dateStr, dynamic timeStr) {
    try {
      if (dateStr == null) return DateTime(1970);
      if (dateStr is Timestamp) return dateStr.toDate();
      if (dateStr is DateTime) return dateStr;
      final date = DateTime.parse(dateStr.toString());
      if (timeStr != null && timeStr.toString().contains(':')) {
        final parts = timeStr.toString().split(':');
        return DateTime(
          date.year,
          date.month,
          date.day,
          int.parse(parts[0]),
          int.parse(parts[1]),
        );
      }
      return date;
    } catch (e) {
      return DateTime(1970);
    }
  }

  String formatDate(dynamic dateStr, dynamic timeStr) {
    if (dateStr == null) return 'N/A';
    final dt = _parseDateTime(dateStr, timeStr);
    if (dt.year == 1970) return dateStr.toString();
    return DateFormat('dd MMM yyyy, HH:mm').format(dt);
  }

  Future<void> downloadPDF() async {
    final customer = selectedCustomer.value;
    if (customer == null || customerJobs.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'No data to generate PDF',
        type: SnackType.error,
      );
      return;
    }

    try {
      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (context) => [
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Waste Report',
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.green,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Customer Name: ${customer['customerName'] ?? 'N/A'}'),
                pw.Text('Address: ${customer['customerAddress'] ?? 'N/A'}'),
                pw.Text('Email: ${customer['customerEmail'] ?? 'N/A'}'),
                pw.Text('Total Waste Jobs: ${customerJobs.length}'),
              ],
            ),
            pw.SizedBox(height: 20),
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Job Ref', 'Skip Num', 'Quantity', 'Weight'],
              data: customerJobs
                  .map(
                    (job) => [
                      formatDate(job['jobDate'], job['jobTime']),
                      job['jobReference'] ?? 'N/A',
                      job['wasteManagement']?['skipNumber'] ?? 'N/A',
                      job['wasteManagement']?['quantity'] ?? 'N/A',
                      job['wasteManagement']?['weight'] ?? 'N/A',
                    ],
                  )
                  .toList(),
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.green),
              cellHeight: 30,
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerLeft,
                3: pw.Alignment.centerLeft,
                4: pw.Alignment.centerLeft,
              },
            ),
          ],
        ),
      );

      final output = await getTemporaryDirectory();
      final file = File(
        "${output.path}/${customer['customerName'].toString().replaceAll(' ', '_')}_Waste_Report.pdf",
      );
      await file.writeAsBytes(await pdf.save());

      // Direct download using FilePicker
      await FilePicker.platform.saveFile(
        fileName: "${customer['customerName'].toString().replaceAll(' ', '_')}_Waste_Report.pdf",
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        bytes: await pdf.save(),
      );

      AppSnackbar().show(
        title: 'Success',
        message: 'Report generated successfully',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to generate PDF: $e',
        type: SnackType.error,
      );
    }
  }
}
