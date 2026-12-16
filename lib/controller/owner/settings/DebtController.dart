import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:day_done/model/collectible.dart';
import 'package:day_done/model/money.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/configure/api_config.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/model/DebtModel.dart';
import 'package:day_done/model/InvoiceModel.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:excel/excel.dart' as excel_lib;
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

enum ExportType { excel, pdf }

class DebtController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── UI state ────────────────────────────────────────────────────────────────
  final selectedFilter = "All".obs;
  final expandedIndex = (-1).obs;
  final isLoading = true.obs;
  final selectedDateFilter = Rx<DateTime?>(null);

  // ── Export bottom sheet state ────────────────────────────────────────────────
  final exportType = ExportType.excel.obs;
  final includeAllCustomers = true.obs;
  final includeOverdueOnly = false.obs;

  // ── Reactive data ────────────────────────────────────────────────────────────
  final allDebts = <DebtModel>[].obs;
  final tenantInfo = <String, dynamic>{}.obs;

  StreamSubscription? _jobsSub;
  StreamSubscription? _customersSub;

  // ── PDF colors ───────────────────────────────────────────────────────────────
  static const _pdfBlue = PdfColor.fromInt(0xFF1565C0);
  static const _pdfBlueLine = PdfColor.fromInt(0xFF90CAF9);
  static const _pdfGrey50 = PdfColor.fromInt(0xFFFAFAFA);
  static const _pdfGrey100 = PdfColor.fromInt(0xFFF5F5F5);
  static const _pdfGrey200 = PdfColor.fromInt(0xFFEEEEEE);
  static const _pdfGrey400 = PdfColor.fromInt(0xFFBDBDBD);
  static const _pdfGrey600 = PdfColor.fromInt(0xFF757575);
  static const _pdfGrey700 = PdfColor.fromInt(0xFF616161);
  static const _pdfRed = PdfColor.fromInt(0xFFD32F2F);

  // ────────────────────────────────────────────────────────────────────────────
  //  Lifecycle
  // ────────────────────────────────────────────────────────────────────────────

  @override
  void onInit() {
    super.onInit();
    _fetchData();
  }

  @override
  void onClose() {
    _jobsSub?.cancel();
    _customersSub?.cancel();
    super.onClose();
  }

  // ────────────────────────────────────────────────────────────────────────────
  //  Data fetching
  // ────────────────────────────────────────────────────────────────────────────

  void _fetchData() {
    final String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      isLoading.value = false;
      return;
    }

    isLoading.value = true;

    _customersSub = _db
        .collection('customers')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen(
          (customerSnap) {
            final customersData = {
              for (var doc in customerSnap.docs)
                doc.id: {
                  'id': doc.id,
                  'name':
                      doc.data()['fullName'] ??
                      doc.data()['name'] ??
                      'Unknown Customer',
                  'email': doc.data()['email'] ?? '',
                  'phone':
                      doc.data()['phoneNumber'] ?? doc.data()['phone'] ?? '',
                },
            };

            _jobsSub?.cancel();
            _jobsSub = _db
                .collection('jobs')
                .where('tenantId', isEqualTo: tenantId)
                .where(
                  'paymentStatus',
                  whereIn: ['pending', 'partial', 'overdue'],
                )
                .snapshots()
                .listen(
                  (jobSnap) {
                    _processDebts(jobSnap.docs, customersData);
                    isLoading.value = false;
                  },
                  onError: (e) {
                    debugPrint("Error fetching jobs: $e");
                    isLoading.value = false;
                  },
                );
          },
          onError: (e) {
            debugPrint("Error fetching customers: $e");
            isLoading.value = false;
          },
        );

    _fetchTenantInfo(tenantId);
  }

  Future<void> _fetchTenantInfo(String tenantId) async {
    try {
      final doc = await _db.collection('tenants').doc(tenantId).get();
      if (doc.exists) tenantInfo.value = doc.data() ?? {};
    } catch (e) {
      debugPrint("Error fetching tenant info: $e");
    }
  }

  void _processDebts(
    List<QueryDocumentSnapshot> jobDocs,
    Map<String, dynamic> customersData,
  ) {
    final Map<String, DebtModel> debtMap = {};

    for (var doc in jobDocs) {
      final data = doc.data() as Map<String, dynamic>;
      final double remaining = collectibleAmount(data);

      if (!isOutstanding(remaining)) continue;

      // Future work (e.g. a recurring job booked for later) is not debt yet.
      if (!isDueForDebtList(data)) continue;

      final String customerId = data['customerId'] ?? 'unknown';
      final customer = customersData[customerId];
      final String customerName =
          customer?['name'] ?? data['customerName'] ?? 'Unknown Customer';
      final String customerEmail = customer?['email'] ?? '';
      final String customerPhone = customer?['phone'] ?? '';
      final double credit = remaining; // For model compatibility

      String dueIn = "Due today";
      DateTime? dueDate;

      // A deposit is due from the day the quote was accepted, not the work date.
      final dueFrom =
          (isAwaitingDeposit(data) ? data['quotationAcceptedAt'] : null) ??
          data['scheduledAt'];
      if (dueFrom != null) {
        dueDate = (dueFrom as Timestamp).toDate();
        final today = DateTime(
          DateTime.now().year,
          DateTime.now().month,
          DateTime.now().day,
        );
        final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
        final diff = today.difference(due).inDays;

        if (diff > 0) {
          dueIn = "$diff days overdue";
        } else if (diff == 0) {
          dueIn = "Due today";
        } else {
          dueIn = "Due in ${diff.abs()} days";
        }
      }

      final invoice = InvoiceModel(
        title: data['title'] ?? 'Untitled Job',
        jobId: data['jobId'] ?? doc.id,
        amount: "£${remaining.toStringAsFixed(2)}",
        remainingAmount: remaining,
        dueDate: dueDate != null
            ? DateFormat('d MMM yyyy').format(dueDate)
            : 'Not set',
        dueIn: dueIn,
        credit: credit,
        scheduledAt: dueDate,
        lastReminderSent: data['lastPaymentReminderSent'] != null
            ? (data['lastPaymentReminderSent'] as Timestamp).toDate()
            : null,
        reminderCount: data['paymentReminderCount'] ?? 0,
      );

      if (!debtMap.containsKey(customerId)) {
        debtMap[customerId] = DebtModel(
          customerId: customerId,
          name: customerName,
          email: customerEmail,
          phone: customerPhone,
          totalOwed: 0,
          status: "Pending",
          invoices: [],
        );
      }

      final current = debtMap[customerId]!;

      // Update status to the most overdue one if applicable
      String updatedStatus = current.status;
      if (dueIn.contains("overdue")) {
        // If current status isn't descriptive or this one is 'more' overdue, update it
        if (!updatedStatus.contains("overdue") ||
            dueIn.length > updatedStatus.length) {
          updatedStatus = dueIn;
        }
      } else if (updatedStatus == "Pending") {
        updatedStatus = dueIn;
      }

      debtMap[customerId] = DebtModel(
        customerId: customerId,
        name: customerName,
        email: customerEmail,
        phone: customerPhone,
        totalOwed: current.totalOwed + remaining,
        status: updatedStatus,
        invoices: [...current.invoices, invoice],
      );
    }

    allDebts.value = debtMap.values.toList()
      ..sort((a, b) => b.totalOwed.compareTo(a.totalOwed));
  }

  // ────────────────────────────────────────────────────────────────────────────
  //  Getters
  // ────────────────────────────────────────────────────────────────────────────

  List<DebtModel> get filteredDebts {
    final f = selectedFilter.value;
    final date = selectedDateFilter.value;

    List<DebtModel> list = allDebts.toList();
    if (f != "All") {
      list = list.where((e) => e.status == f).toList();
    }

    if (date != null) {
      final filteredList = <DebtModel>[];
      for (final debt in list) {
        final matchingInvoices = debt.invoices.where((i) {
          if (i.scheduledAt == null) return false;
          return i.scheduledAt!.year == date.year &&
              i.scheduledAt!.month == date.month &&
              i.scheduledAt!.day == date.day;
        }).toList();

        if (matchingInvoices.isNotEmpty) {
          final total = matchingInvoices.fold<double>(
            0,
            (sum, i) => sum + i.remainingAmount,
          );
          filteredList.add(
            DebtModel(
              customerId: debt.customerId,
              name: debt.name,
              email: debt.email,
              phone: debt.phone,
              totalOwed: total,
              status: debt.status,
              invoices: matchingInvoices,
            ),
          );
        }
      }
      return filteredList;
    }

    return list;
  }

  String get totalOutstanding {
    final total = filteredDebts.fold<double>(
      0,
      (sum, item) => sum + item.totalOwed,
    );
    return "£${total.toStringAsFixed(2)}";
  }

  int get customersCount => filteredDebts.length;

  // ────────────────────────────────────────────────────────────────────────────
  //  UI actions
  // ────────────────────────────────────────────────────────────────────────────

  void changeFilter(String value) {
    selectedFilter.value = value;
    expandedIndex.value = -1;
  }

  void setDateFilter(DateTime? date) {
    selectedDateFilter.value = date;
    expandedIndex.value = -1;
  }

  void toggleExpand(int index) {
    expandedIndex.value = expandedIndex.value == index ? -1 : index;
  }

  void selectExportType(ExportType type) => exportType.value = type;
  void toggleAllCustomers(bool? v) {
    includeAllCustomers.value = v ?? false;
    if (includeAllCustomers.value) includeOverdueOnly.value = false;
  }

  void toggleOverdueOnly(bool? v) {
    includeOverdueOnly.value = v ?? false;
    if (includeOverdueOnly.value) includeAllCustomers.value = false;
  }

  // ────────────────────────────────────────────────────────────────────────────
  //  Send Reminder Logic
  // ────────────────────────────────────────────────────────────────────────────

  Map<String, bool> getReminderMethods(DebtModel customer) {
    final prefs = tenantInfo['communicationPreferences']?['reminder'] ?? {};

    // Use specific preference or fall back to global settings (matching React logic)
    final bool prefEmail =
        prefs['email'] ?? tenantInfo['sendEmailReminders'] ?? true;
    final bool prefSMS =
        prefs['sms'] ?? tenantInfo['sendSMSReminders'] ?? false;

    final int credits =
        int.tryParse(tenantInfo['credits']?.toString() ?? '0') ?? 0;
    final String plan = (tenantInfo['plan'] ?? 'free').toString().toLowerCase();
    final bool isFreePlan = plan == 'free';

    return {
      'email': prefEmail && customer.email.isNotEmpty,
      'sms': prefSMS && customer.phone.isNotEmpty && !isFreePlan && credits > 0,
      'prefEmail': prefEmail,
      'prefSMS': prefSMS,
      'hasEmail': customer.email.isNotEmpty,
      'hasPhone': customer.phone.isNotEmpty,
      'hasCredits': credits > 0,
      'isPro': !isFreePlan,
    };
  }

  bool _isSendingReminder = false;

  Future<void> sendReminder({
    required DebtModel customer,
    required InvoiceModel invoice,
  }) async {
    if (_isSendingReminder) return;
    _isSendingReminder = true;
    try {
      final String? tenantId = AppPreferences.getTenantId();
      if (tenantId == null) throw Exception("Session expired");

      if (!isOutstanding(invoice.remainingAmount)) {
        AppSnackbar().show(
          title: "No Amount Due",
          message: "No outstanding amount to request payment for",
          type: SnackType.error,
        );
        return;
      }

      final methods = getReminderMethods(customer);
      bool willSendEmail = methods['email']!;
      bool willSendSMS = methods['sms']!;

      if (!methods['prefEmail']! && !methods['prefSMS']!) {
        AppSnackbar().show(
          title: "Reminders Disabled",
          message: "Please enable email or SMS reminders in Profile settings.",
          type: SnackType.warning,
        );
        return;
      }

      if (!willSendEmail && !willSendSMS) {
        String msg = "Unable to send reminder.";
        if (methods['prefSMS']! && !methods['hasPhone']!) {
          msg = "Customer phone number is missing.";
        } else if (methods['prefSMS']! && !methods['isPro']!) {
          msg = "SMS reminders require SMS credits (ADDON).";
        } else if (methods['prefSMS']! && !methods['hasCredits']!) {
          msg = "Insufficient SMS credits.";
        } else if (methods['prefEmail']! && !methods['hasEmail']!) {
          msg = "Customer email is missing.";
        }

        AppSnackbar().show(
          title: "Cannot Send",
          message: msg,
          type: SnackType.error,
        );
        return;
      }

      AppSnackbar().show(
        title: "Sending...",
        message: "Preparing payment reminder...",
        type: SnackType.info,
      );

      String? paymentLinkUrl;
      final stripe = tenantInfo['stripe'] as Map<String, dynamic>?;
      final bool isStripeEnabled =
          (stripe != null &&
              (stripe['payoutsEnabled'] == true ||
                  stripe['chargesEnabled'] == true ||
                  (stripe['accountId'] != null &&
                      stripe['accountId'].toString().isNotEmpty))) ||
          tenantInfo['isStripeConnected'] == true;

      final String effectiveTenantId =
          (tenantId.isNotEmpty
                  ? tenantId
                  : (tenantInfo['id']?.toString().isNotEmpty == true
                        ? tenantInfo['id'].toString()
                        : ''))
              .trim();
      final double cleanAmount = double.parse(
        invoice.remainingAmount.clamp(0.0, 9999999.0).toStringAsFixed(2),
      );
      final String recordId = invoice.jobId.trim();
      final String invoiceTitle = invoice.title.trim();
      final String description = invoiceTitle.isNotEmpty
          ? 'Payment for Job: $invoiceTitle'
          : 'Payment for Job: $recordId';

      if (isStripeEnabled &&
          effectiveTenantId.isNotEmpty &&
          recordId.isNotEmpty &&
          cleanAmount >= 0.50) {
        final Map<String, dynamic> paymentLinkPayload = {
          'tenantId': effectiveTenantId,
          'amount': cleanAmount,
          'description': description,
          'recordId': recordId,
          'recordType': 'job',
        };

        // 1. Try Firebase callable first (native SDK handles auth and active project)
        try {
          final callable = FirebaseFunctions.instance.httpsCallable(
            'createConnectPaymentLink',
          );
          final res = await callable.call(paymentLinkPayload);
          if (res.data != null) {
            if (res.data is Map) {
              final map = res.data as Map;
              paymentLinkUrl =
                  (map['url'] ??
                          map['paymentLink'] ??
                          map['data']?['url'] ??
                          map['result']?['url'])
                      ?.toString();
            } else if (res.data is String &&
                res.data.toString().startsWith('http')) {
              paymentLinkUrl = res.data.toString();
            }
          }
        } catch (e) {
          debugPrint("DebtController payment link callable error: $e");
        }

        // 2. HTTP POST fallback
        if (paymentLinkUrl == null || paymentLinkUrl.isEmpty) {
          try {
            final user = FirebaseAuth.instance.currentUser;
            final token = await user?.getIdToken();
            final headers = <String, String>{
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            };
            final linkResp = await http.post(
              Uri.parse(ApiConfig.createConnectPaymentLinkUrl),
              headers: headers,
              body: jsonEncode({'data': paymentLinkPayload}),
            );

            if (linkResp.statusCode == 200) {
              final linkData = jsonDecode(linkResp.body);
              if (linkData is Map) {
                final resultObj =
                    linkData['result'] ?? linkData['data'] ?? linkData;
                if (resultObj is Map) {
                  paymentLinkUrl =
                      (resultObj['url'] ??
                              resultObj['paymentLink'] ??
                              resultObj['data']?['url'])
                          ?.toString();
                } else if (resultObj is String &&
                    resultObj.startsWith('http')) {
                  paymentLinkUrl = resultObj;
                }
              }
            }
          } catch (e) {
            debugPrint("DebtController payment link HTTP error: $e");
          }
        }
      }

      // The reminder SMS lists the ways this job can be paid.
      final jobSnap = await _db.collection('jobs').doc(invoice.jobId).get();

      final reminderData = {
        'tenantId': tenantId,
        'allowedPaymentMethods':
            jobSnap.data()?['allowedPaymentMethods'] ?? [],
        'jobId': invoice.jobId,
        'customerId': customer.customerId,
        'customerName': customer.name,
        'customerPhone': customer.phone,
        'customerEmail': customer.email,
        'amountDue': invoice.remainingAmount,
        'paymentLink': paymentLinkUrl,
        'jobReference': invoice.jobId,
        'jobName': invoice.title,
        'communicationMethod': {'email': willSendEmail, 'sms': willSendSMS},
      };

      final List<Future<http.Response>> requests = [];
      final List<String> sentMethods = [];

      // The reminder functions only accept a signed-in owner or manager.
      final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
      final reminderHeaders = <String, String>{
        'Content-Type': 'application/json',
        if (idToken != null) 'Authorization': 'Bearer $idToken',
      };

      if (willSendEmail) {
        sentMethods.add("Email");
        requests.add(
          http.post(
            Uri.parse(ApiConfig.sendPaymentReminderEmailUrl),
            headers: reminderHeaders,
            body: jsonEncode({'data': reminderData}),
          ),
        );
      }

      if (willSendSMS) {
        sentMethods.add("SMS");
        requests.add(
          http.post(
            Uri.parse(ApiConfig.sendPaymentReminderSMSUrl),
            headers: reminderHeaders,
            body: jsonEncode({'data': reminderData}),
          ),
        );
      }

      final responses = await Future.wait(requests);
      bool anySuccess = false;
      final List<String> succeeded = [];
      int remainingCredits = -1;
      List<String> errorMessages = [];

      for (var i = 0; i < responses.length; i++) {
        if (responses[i].statusCode == 200) {
          anySuccess = true;
          succeeded.add(sentMethods[i]);
          final data = jsonDecode(responses[i].body);
          if (data['result']?['remainingCredits'] != null) {
            remainingCredits = data['result']['remainingCredits'];
          }
        } else {
          // Attempt to extract the error message from the backend response
          try {
            final errorData = jsonDecode(responses[i].body);
            if (errorData['error']?['message'] != null) {
              errorMessages.add(
                "${sentMethods[i]} Error: ${errorData['error']['message']}",
              );
            } else {
              errorMessages.add(
                "${sentMethods[i]} Error: Status ${responses[i].statusCode}",
              );
            }
          } catch (_) {
            errorMessages.add(
              "${sentMethods[i]} Error: Status ${responses[i].statusCode} - ${responses[i].body}",
            );
          }
        }
      }

      if (anySuccess) {
        String successMsg = "Reminder sent via ${succeeded.join(' & ')}!";
        if (remainingCredits >= 0) {
          successMsg += " ($remainingCredits credits left)";
        }

        AppSnackbar().show(
          title: errorMessages.isEmpty ? "Success" : "Partly Sent",
          message: errorMessages.isEmpty
              ? successMsg
              : "$successMsg ${errorMessages.join(' | ')}",
          type: errorMessages.isEmpty ? SnackType.success : SnackType.warning,
        );
        _fetchTenantInfo(tenantId);
      } else {
        throw Exception(
          errorMessages.isNotEmpty
              ? errorMessages.join(" | ")
              : "Failed to send reminder via selected methods",
        );
      }
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to send reminder: $e",
        type: SnackType.error,
      );
    } finally {
      _isSendingReminder = false;
    }
  }

  // ────────────────────────────────────────────────────────────────────────────
  //  Export orchestration
  // ────────────────────────────────────────────────────────────────────────────

  void exportReport() async {
    List<DebtModel> exportData;

    if (includeOverdueOnly.value) {
      exportData = allDebts
          .where(
            (e) => e.invoices.any(
              (i) => i.dueIn.toLowerCase().contains("overdue"),
            ),
          )
          .toList();
    } else if (includeAllCustomers.value) {
      exportData = allDebts;
    } else {
      exportData = filteredDebts;
    }

    if (exportData.isEmpty) {
      AppSnackbar().show(
        title: 'No Data',
        message: 'No records found for the selected filter.',
        type: SnackType.warning,
      );
      return;
    }

    Get.back(); // Close bottom sheet

    AppSnackbar().show(
      title: 'Exporting',
      message: 'Generating ${exportType.value.name.toUpperCase()} report...',
      type: SnackType.info,
    );

    try {
      if (exportType.value == ExportType.pdf) {
        await _exportToPdf(exportData);
      } else {
        await _exportToExcel(exportData);
      }
    } catch (e) {
      debugPrint("Export error: $e");
      AppSnackbar().show(
        title: 'Export Failed',
        message: 'Could not generate report. Please try again.',
        type: SnackType.error,
      );
    }
  }

  // ────────────────────────────────────────────────────────────────────────────
  //  PDF export
  // ────────────────────────────────────────────────────────────────────────────

  Future<void> _exportToPdf(List<DebtModel> data) async {
    final pdf = pw.Document();

    final String businessName =
        tenantInfo['businessName'] ?? "DayDone Business";
    final String businessEmail = tenantInfo['email'] ?? "";
    final String businessPhone =
        tenantInfo['phoneNumber'] ?? tenantInfo['phone'] ?? "";
    final String dateStr = DateFormat('dd/MM/yyyy').format(DateTime.now());
    final String grandTotal = totalOutstanding;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 40),

        // ── Header ────────────────────────────────────────────────────────────
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Brand block
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      "DAYDONE",
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: _pdfBlue,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      "Business Management Platform",
                      style: const pw.TextStyle(
                        fontSize: 8,
                        color: _pdfGrey700,
                      ),
                    ),
                  ],
                ),
                // Page number
                pw.Text(
                  "Page ${context.pageNumber}",
                  style: const pw.TextStyle(fontSize: 8, color: _pdfGrey700),
                ),
              ],
            ),
            pw.SizedBox(height: 6),
            // Blue divider line
            pw.Container(height: 1, color: _pdfBlueLine),
            pw.SizedBox(height: 16),
          ],
        ),

        // ── Footer ────────────────────────────────────────────────────────────
        footer: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(height: 16),
            pw.Container(height: 0.5, color: _pdfGrey400),
            pw.SizedBox(height: 5),
            pw.Text(
              "Generated by DayDone on $dateStr",
              style: const pw.TextStyle(fontSize: 8, color: _pdfGrey600),
            ),
          ],
        ),

        // ── Body ──────────────────────────────────────────────────────────────
        build: (context) => [
          // Business info
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                businessName.toUpperCase(),
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              if (businessEmail.isNotEmpty)
                pw.Text(businessEmail, style: const pw.TextStyle(fontSize: 10)),
              if (businessPhone.isNotEmpty)
                pw.Text(businessPhone, style: const pw.TextStyle(fontSize: 10)),
            ],
          ),
          pw.SizedBox(height: 20),

          // Report title
          pw.Text(
            "Debt List Report",
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            "Generated: $dateStr",
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 3),
          pw.Row(
            children: [
              pw.Text(
                "Total Outstanding: ",
                style: const pw.TextStyle(fontSize: 10),
              ),
              pw.Text(
                grandTotal,
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 25),

          // Table
          pw.Table(
            columnWidths: const {
              0: pw.FlexColumnWidth(2.5), // Customer
              1: pw.FlexColumnWidth(2.0), // Job
              2: pw.FlexColumnWidth(1.5), // Amount Owed
              3: pw.FlexColumnWidth(1.5), // Due Date
              4: pw.FlexColumnWidth(2.0), // Status
            },
            children: [
              // Header row
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: _pdfBlue),
                children: [
                  _pdfHeaderCell("Customer"),
                  _pdfHeaderCell("Job"),
                  _pdfHeaderCell("Amount Owed"),
                  _pdfHeaderCell("Due Date"),
                  _pdfHeaderCell("Status"),
                ],
              ),
              // Data + subtotal + grand total rows
              ..._buildPdfTableRows(data, grandTotal),
            ],
          ),
        ],
      ),
    );

    final directory = await getTemporaryDirectory();
    final fileName =
        "daydone-accounts-receivable-${DateFormat('yyyy-MM-dd').format(DateTime.now())}.pdf";
    final file = File("${directory.path}/$fileName");
    await file.writeAsBytes(await pdf.save());

    // Direct download using FilePicker
    await FilePicker.platform.saveFile(
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      bytes: await pdf.save(),
    );
  }

  // ── PDF helper: header cell ─────────────────────────────────────────────────
  pw.Widget _pdfHeaderCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontWeight: pw.FontWeight.bold,
          fontSize: 9,
        ),
      ),
    );
  }

  // ── PDF helper: data cell ───────────────────────────────────────────────────
  pw.Widget _pdfCell(
    String text, {
    bool bold = false,
    PdfColor? color,
    double size = 8,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: size,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
        ),
      ),
    );
  }

  // ── PDF helper: build all table rows ────────────────────────────────────────
  List<pw.TableRow> _buildPdfTableRows(
    List<DebtModel> data,
    String grandTotal,
  ) {
    final List<pw.TableRow> rows = [];

    for (final customer in data) {
      for (int i = 0; i < customer.invoices.length; i++) {
        final job = customer.invoices[i];
        final isOverdue = job.dueIn.contains("overdue");
        final rowBg = rows.length % 2 != 0 ? _pdfGrey50 : PdfColors.white;

        rows.add(
          pw.TableRow(
            decoration: pw.BoxDecoration(
              color: rowBg,
              border: const pw.Border(
                bottom: pw.BorderSide(color: _pdfGrey100, width: 0.5),
              ),
            ),
            children: [
              // Customer name — shown only on first invoice row
              _pdfCell(i == 0 ? customer.name : "", bold: i == 0),
              _pdfCell(job.title),
              _pdfCell(job.amount),
              _pdfCell(job.dueDate),
              _pdfCell(job.dueIn, color: isOverdue ? _pdfRed : PdfColors.black),
            ],
          ),
        );
      }

      // Subtotal row
      rows.add(
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _pdfGrey200),
          children: [
            _pdfCell("Subtotal", bold: true),
            _pdfCell(""),
            _pdfCell(customer.formattedAmount, bold: true),
            _pdfCell(""),
            _pdfCell(""),
          ],
        ),
      );
    }

    // Grand total row
    rows.add(
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: _pdfGrey400),
        children: [
          _pdfCell("TOTAL OUTSTANDING", bold: true, size: 9),
          _pdfCell(""),
          _pdfCell(grandTotal, bold: true, size: 9),
          _pdfCell(""),
          _pdfCell(""),
        ],
      ),
    );

    return rows;
  }

  // ────────────────────────────────────────────────────────────────────────────
  //  Excel export  (unchanged)
  // ────────────────────────────────────────────────────────────────────────────

  Future<void> _exportToExcel(List<DebtModel> data) async {
    final excel = excel_lib.Excel.createExcel();
    final String defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
    excel.rename(defaultSheet, 'Accounts Receivable');
    final sheet = excel['Accounts Receivable'];

    sheet.setColumnWidth(0, 30);
    sheet.setColumnWidth(1, 40);
    sheet.setColumnWidth(2, 20);
    sheet.setColumnWidth(3, 20);
    sheet.setColumnWidth(4, 20);

    sheet.appendRow([excel_lib.TextCellValue("Debt List Report")]);
    sheet.appendRow([
      excel_lib.TextCellValue(
        "Date: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}",
      ),
    ]);
    sheet.appendRow([
      excel_lib.TextCellValue("Total Outstanding: $totalOutstanding"),
    ]);
    sheet.appendRow([]);

    sheet.appendRow([
      excel_lib.TextCellValue("Customer"),
      excel_lib.TextCellValue("Job Title"),
      excel_lib.TextCellValue("Due Date"),
      excel_lib.TextCellValue("Status"),
      excel_lib.TextCellValue("Amount"),
    ]);

    for (var customer in data) {
      for (int i = 0; i < customer.invoices.length; i++) {
        final job = customer.invoices[i];
        sheet.appendRow([
          excel_lib.TextCellValue(i == 0 ? customer.name : ""),
          excel_lib.TextCellValue(job.title),
          excel_lib.TextCellValue(job.dueDate),
          excel_lib.TextCellValue(job.dueIn),
          excel_lib.TextCellValue(job.amount),
        ]);
      }
      sheet.appendRow([
        excel_lib.TextCellValue("Subtotal"),
        excel_lib.TextCellValue(""),
        excel_lib.TextCellValue(""),
        excel_lib.TextCellValue(""),
        excel_lib.TextCellValue(customer.formattedAmount),
      ]);
    }

    sheet.appendRow([]);
    sheet.appendRow([
      excel_lib.TextCellValue("TOTAL OUTSTANDING"),
      excel_lib.TextCellValue(""),
      excel_lib.TextCellValue(""),
      excel_lib.TextCellValue(""),
      excel_lib.TextCellValue(totalOutstanding),
    ]);

    final directory = await getTemporaryDirectory();
    final file = File(
      "${directory.path}/debt_list_${DateTime.now().millisecondsSinceEpoch}.xlsx",
    );
    final bytes = excel.save();
    if (bytes != null) {
      await file.writeAsBytes(bytes);
      // Direct download using FilePicker
      await FilePicker.platform.saveFile(
        fileName: file.path.split('/').last,
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
        bytes: Uint8List.fromList(bytes),
      );
    }
  }
}
