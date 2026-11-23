import 'dart:async';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/services/file_share/file_share_io.dart';
import 'package:day_done/configure/custom_snackbar.dart';

class ProfitLossController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  var isLoading = true.obs;
  var preset = 'thisMonth'.obs;
  var customStart = Rxn<DateTime>();
  var customEnd = Rxn<DateTime>();
  var expenses = <Map<String, dynamic>>[].obs;
  var jobs = <Map<String, dynamic>>[].obs;
  var tenantName = 'Business Name'.obs;
  var exportingPdf = false.obs;
  var exportingCsv = false.obs;

  StreamSubscription? _expensesSub;
  StreamSubscription? _jobsSub;

  @override
  void onInit() {
    super.onInit();
    loadData();
  }

  @override
  void onClose() {
    _expensesSub?.cancel();
    _jobsSub?.cancel();
    super.onClose();
  }

  void loadData() async {
    final tenantId = AppPreferences.getTenantId() ?? '';
    if (tenantId.isEmpty) {
      isLoading.value = false;
      return;
    }

    isLoading.value = true;

    // Fetch tenant details for business name
    try {
      final tenantDoc = await _db.collection('tenants').doc(tenantId).get();
      if (tenantDoc.exists) {
        tenantName.value = tenantDoc.data()?['businessName'] ?? 'Business Name';
      }
    } catch (_) {}

    // Listen to Expenses
    _expensesSub?.cancel();
    _expensesSub = _db
        .collection('expenses')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen((snap) {
      expenses.value = snap.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
      _checkLoadingDone();
    }, onError: (_) => _checkLoadingDone());

    // Listen to Jobs
    _jobsSub?.cancel();
    _jobsSub = _db
        .collection('jobs')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen((snap) {
      jobs.value = snap.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
      _checkLoadingDone();
    }, onError: (_) => _checkLoadingDone());
  }

  void _checkLoadingDone() {
    isLoading.value = false;
  }

  bool _isInRange(dynamic dateish, DateTime start, DateTime end) {
    if (dateish == null) return false;
    DateTime? d = _parseDate(dateish);
    if (d == null) return false;
    return d.millisecondsSinceEpoch >= start.millisecondsSinceEpoch &&
        d.millisecondsSinceEpoch <= end.millisecondsSinceEpoch;
  }

  DateTime? _parseDate(dynamic dateish) {
    if (dateish == null) return null;
    if (dateish is Timestamp) return dateish.toDate();
    if (dateish is DateTime) return dateish;
    if (dateish is String) return DateTime.tryParse(dateish);
    return null;
  }

  Map<String, DateTime> get range {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime start;
    DateTime end;

    switch (preset.value) {
      case 'today':
        start = today;
        end = today.add(const Duration(hours: 23, minutes: 59, seconds: 59));
        break;
      case 'thisWeek':
        final day = today.weekday;
        final diff = day == 7 ? 6 : day - 1;
        start = today.subtract(Duration(days: diff));
        end = today.add(const Duration(days: 1)).subtract(const Duration(seconds: 1));
        break;
      case 'thisMonth':
        start = DateTime(now.year, now.month, 1);
        end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
        break;
      case 'lastMonth':
        start = DateTime(now.year, now.month - 1, 1);
        end = DateTime(now.year, now.month, 0, 23, 59, 59);
        break;
      case 'thisYear':
        start = DateTime(now.year, 1, 1);
        end = now;
        break;
      case 'custom':
        start = customStart.value ?? today;
        end = customEnd.value ?? start.add(const Duration(days: 1)).subtract(const Duration(seconds: 1));
        break;
      default:
        start = today;
        end = today;
    }
    return {'startDate': start, 'endDate': end};
  }

  Map<String, double> get summary {
    final r = range;
    final start = r['startDate']!;
    final end = r['endDate']!;

    double income = 0.0;
    for (final job in jobs) {
      final payments = List<dynamic>.from(job['paymentRecords'] ?? []);
      for (final p in payments) {
        if (p['status'] == 'verified' || p['status'] == 'succeeded') {
          if (_isInRange(p['createdAt'], start, end)) {
            income += double.tryParse(p['amount']?.toString() ?? '0') ?? 0.0;
          }
        }
      }
    }

    double jobExpenses = 0.0;
    double businessExpenses = 0.0;
    for (final e in expenses) {
      if (e['status'] == 'archived') continue;
      if (_isInRange(e['incurredAt'], start, end)) {
        final double amt = double.tryParse(e['amount']?.toString() ?? '0') ?? 0.0;
        if (e['type'] == 'job') {
          jobExpenses += amt;
        } else if (e['type'] == 'business') {
          businessExpenses += amt;
        }
      }
    }

    final netProfit = income - jobExpenses - businessExpenses;

    return {
      'income': income,
      'jobExpenses': jobExpenses,
      'businessExpenses': businessExpenses,
      'netProfit': netProfit,
    };
  }

  Map<String, List<Map<String, dynamic>>> get breakdown {
    final r = range;
    final start = r['startDate']!;
    final end = r['endDate']!;

    final Map<String, double> jobCats = {};
    final Map<String, double> bizCats = {};

    for (final e in expenses) {
      if (e['status'] == 'archived') continue;
      if (_isInRange(e['incurredAt'], start, end)) {
        final String name = e['categoryName'] ?? e['categoryId'] ?? 'Uncategorised';
        final double amt = double.tryParse(e['amount']?.toString() ?? '0') ?? 0.0;
        if (e['type'] == 'job') {
          jobCats[name] = (jobCats[name] ?? 0.0) + amt;
        } else if (e['type'] == 'business') {
          bizCats[name] = (bizCats[name] ?? 0.0) + amt;
        }
      }
    }

    final List<Map<String, dynamic>> jobBreakdown = jobCats.entries.map((ent) => {
      'categoryName': ent.key,
      'amount': ent.value,
    }).toList();
    jobBreakdown.sort((a, b) => b['amount'].compareTo(a['amount']));

    final List<Map<String, dynamic>> bizBreakdown = bizCats.entries.map((ent) => {
      'categoryName': ent.key,
      'amount': ent.value,
    }).toList();
    bizBreakdown.sort((a, b) => b['amount'].compareTo(a['amount']));

    return {
      'jobCategories': jobBreakdown,
      'businessCategories': bizBreakdown,
    };
  }

  List<Map<String, dynamic>> get monthlyTrend {
    final r = range;
    final start = r['startDate']!;
    final end = r['endDate']!;

    final fromYear = start.year;
    final fromMonth = start.month;
    final toYear = end.year;
    final toMonth = end.month;

    final List<Map<String, int>> months = [];
    int year = fromYear;
    int month = fromMonth;

    while (year < toYear || (year == toYear && month <= toMonth)) {
      months.add({'year': year, 'month': month});
      month += 1;
      if (month > 12) {
        month = 1;
        year += 1;
      }
    }

    final Map<String, Map<String, double>> monthlyMap = {};

    for (final job in jobs) {
      final payments = List<dynamic>.from(job['paymentRecords'] ?? []);
      for (final p in payments) {
        if (p['status'] == 'verified' || p['status'] == 'succeeded') {
          if (_isInRange(p['createdAt'], start, end)) {
            final dt = _parseDate(p['createdAt']);
            if (dt != null) {
              final key = "${dt.year}-${dt.month}";
              if (!monthlyMap.containsKey(key)) {
                monthlyMap[key] = {'income': 0.0, 'expenses': 0.0};
              }
              monthlyMap[key]!['income'] = monthlyMap[key]!['income']! +
                  (double.tryParse(p['amount']?.toString() ?? '0') ?? 0.0);
            }
          }
        }
      }
    }

    for (final e in expenses) {
      if (e['status'] == 'archived') continue;
      if (_isInRange(e['incurredAt'], start, end)) {
        final dt = _parseDate(e['incurredAt']);
        if (dt != null) {
          final key = "${dt.year}-${dt.month}";
          if (!monthlyMap.containsKey(key)) {
            monthlyMap[key] = {'income': 0.0, 'expenses': 0.0};
          }
          monthlyMap[key]!['expenses'] = monthlyMap[key]!['expenses']! +
              (double.tryParse(e['amount']?.toString() ?? '0') ?? 0.0);
        }
      }
    }

    return months.map((m) {
      final y = m['year']!;
      final mo = m['month']!;
      final key = "$y-$mo";
      final data = monthlyMap[key] ?? {'income': 0.0, 'expenses': 0.0};
      final income = data['income']!;
      final exp = data['expenses']!;
      final profit = income - exp;

      final label = DateFormat('MMM yyyy').format(DateTime(y, mo));

      return {
        'label': label,
        'income': income,
        'expenses': exp,
        'profit': profit,
        'year': y,
        'month': mo,
      };
    }).toList();
  }

  Map<String, double>? get totalMonthly {
    final list = monthlyTrend;
    if (list.isEmpty) return null;
    double income = 0.0;
    double expenses = 0.0;
    double profit = 0.0;

    for (final m in list) {
      income += m['income'] ?? 0.0;
      expenses += m['expenses'] ?? 0.0;
      profit += m['profit'] ?? 0.0;
    }

    return {
      'income': income,
      'expenses': expenses,
      'profit': profit,
    };
  }

  String get presetLabel {
    switch (preset.value) {
      case 'today':
        return 'Today';
      case 'thisWeek':
        return 'This Week';
      case 'thisMonth':
        return 'This Month';
      case 'lastMonth':
        return 'Last Month';
      case 'thisYear':
        return 'This Year';
      case 'custom':
        return 'Custom Range';
      default:
        return 'This Month';
    }
  }

  void exportCSV() async {
    if (exportingCsv.value) return;
    exportingCsv.value = true;
    try {
      final s = summary;
      final b = breakdown;
      final t = monthlyTrend;
      final tot = totalMonthly;
      final r = range;

      final csvBuffer = StringBuffer();

      void push(List<String> cells) {
        csvBuffer.writeln(cells.map((cell) {
          final str = cell.replaceAll('"', '""');
          if (str.contains(',') || str.contains('"') || str.contains('\n') || str.contains('\r')) {
            return '"$str"';
          }
          return str;
        }).join(','));
      }

      push(['Profit & Loss Report']);
      push(['Business', tenantName.value]);
      
      final startLabel = r['startDate'] != null ? DateFormat('dd MMM yyyy').format(r['startDate']!) : '';
      final endLabel = r['endDate'] != null ? DateFormat('dd MMM yyyy').format(r['endDate']!) : '';
      push(['Period', "$presetLabel ($startLabel - $endLabel)"]);
      push(['Generated', DateFormat('dd MMM yyyy HH:mm').format(DateTime.now())]);
      push([]);

      push(['Profit & Loss Summary']);
      push(['Metric', 'Amount']);
      push(['Income', s['income']!.toStringAsFixed(2)]);
      push(['Job Expenses', s['jobExpenses']!.toStringAsFixed(2)]);
      push(['Business Expenses', s['businessExpenses']!.toStringAsFixed(2)]);
      push(['Net Profit', s['netProfit']!.toStringAsFixed(2)]);
      push([]);

      push(['Expense Breakdown']);
      if (b['jobCategories']!.isNotEmpty) {
        push(['Job Expenses']);
        push(['Category', 'Amount']);
        for (final cat in b['jobCategories']!) {
          push([cat['categoryName'], cat['amount'].toStringAsFixed(2)]);
        }
        final double jobTotal = b['jobCategories']!.fold(0.0, (sum, c) => sum + (c['amount'] as double));
        push(['Total', jobTotal.toStringAsFixed(2)]);
        push([]);
      }

      if (b['businessCategories']!.isNotEmpty) {
        push(['Business Expenses']);
        push(['Category', 'Amount']);
        for (final cat in b['businessCategories']!) {
          push([cat['categoryName'], cat['amount'].toStringAsFixed(2)]);
        }
        final double bizTotal = b['businessCategories']!.fold(0.0, (sum, c) => sum + (c['amount'] as double));
        push(['Total', bizTotal.toStringAsFixed(2)]);
        push([]);
      }

      push(['Monthly Performance']);
      push(['Month', 'Income', 'Expenses', 'Profit']);
      for (final m in t) {
        push([
          m['label'],
          m['income'].toStringAsFixed(2),
          m['expenses'].toStringAsFixed(2),
          m['profit'].toStringAsFixed(2)
        ]);
      }
      if (tot != null) {
        push([
          'Total',
          tot['income']!.toStringAsFixed(2),
          tot['expenses']!.toStringAsFixed(2),
          tot['profit']!.toStringAsFixed(2)
        ]);
      }

      final bytes = Uint8List.fromList(csvBuffer.toString().codeUnits);
      final filename = "Profit_and_Loss_${presetLabel.replaceAll(' ', '_')}_${DateFormat('yyyyMMdd').format(DateTime.now())}.csv";

      await shareBytes(
        bytes: bytes,
        filename: filename,
        mimeType: 'text/csv',
      );
      AppSnackbar().show(
        title: 'Success',
        message: 'CSV report generated successfully',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to generate CSV: $e',
        type: SnackType.error,
      );
    } finally {
      exportingCsv.value = false;
    }
  }

  void exportPDF() async {
    if (exportingPdf.value) return;
    exportingPdf.value = true;
    try {
      final s = summary;
      final b = breakdown;
      final t = monthlyTrend;
      final tot = totalMonthly;
      final r = range;

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (context) => [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      tenantName.value,
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey900,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Profit & Loss Report',
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Divider(color: PdfColors.grey300, height: 1),
            pw.SizedBox(height: 16),

            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Period: $presetLabel (${DateFormat('dd MMM yyyy').format(r['startDate']!)} - ${DateFormat('dd MMM yyyy').format(r['endDate']!)})',
                      style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 10),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Generated: ${DateFormat('dd MMM yyyy HH:mm').format(DateTime.now())}',
                      style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 10),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 24),

            pw.Text(
              'Summary',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: ['Metric', 'Amount'],
              data: [
                ['Income', '£${s['income']!.toStringAsFixed(2)}'],
                ['Job Expenses', '£${s['jobExpenses']!.toStringAsFixed(2)}'],
                ['Business Expenses', '£${s['businessExpenses']!.toStringAsFixed(2)}'],
                ['Net Profit', '£${s['netProfit']!.toStringAsFixed(2)}'],
              ],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blue600),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
              },
            ),
            pw.SizedBox(height: 24),

            if (b['jobCategories']!.isNotEmpty || b['businessCategories']!.isNotEmpty) ...[
              pw.Text(
                'Expense Breakdown',
                style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900),
              ),
              pw.SizedBox(height: 8),
              if (b['jobCategories']!.isNotEmpty) ...[
                pw.Text('Job Expenses (by Category)', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 4),
                pw.TableHelper.fromTextArray(
                  headers: ['Category', 'Amount'],
                  data: b['jobCategories']!
                      .map((cat) => [cat['categoryName'], '£${cat['amount'].toStringAsFixed(2)}'])
                      .toList(),
                  headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                  headerDecoration: const pw.BoxDecoration(color: PdfColors.blue600),
                  cellAlignments: {
                    0: pw.Alignment.centerLeft,
                    1: pw.Alignment.centerRight,
                  },
                ),
                pw.SizedBox(height: 16),
              ],
              if (b['businessCategories']!.isNotEmpty) ...[
                pw.Text('Business Expenses (by Category)', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 4),
                pw.TableHelper.fromTextArray(
                  headers: ['Category', 'Amount'],
                  data: b['businessCategories']!
                      .map((cat) => [cat['categoryName'], '£${cat['amount'].toStringAsFixed(2)}'])
                      .toList(),
                  headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                  headerDecoration: const pw.BoxDecoration(color: PdfColors.amber600),
                  cellAlignments: {
                    0: pw.Alignment.centerLeft,
                    1: pw.Alignment.centerRight,
                  },
                ),
                pw.SizedBox(height: 24),
              ],
            ],

            pw.Text(
              'Monthly Performance',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: ['Month', 'Income', 'Expenses', 'Profit'],
              data: [
                ...t.map((m) => [
                      m['label'],
                      '£${m['income'].toStringAsFixed(2)}',
                      '£${m['expenses'].toStringAsFixed(2)}',
                      '£${m['profit'].toStringAsFixed(2)}'
                    ]),
                if (tot != null)
                  [
                    'Total',
                    '£${tot['income']!.toStringAsFixed(2)}',
                    '£${tot['expenses']!.toStringAsFixed(2)}',
                    '£${tot['profit']!.toStringAsFixed(2)}'
                  ],
              ],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey800),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
                2: pw.Alignment.centerRight,
                3: pw.Alignment.centerRight,
              },
            ),
          ],
        ),
      );

      final bytes = await pdf.save();
      final filename = "Profit_and_Loss_${presetLabel.replaceAll(' ', '_')}_${DateFormat('yyyyMMdd').format(DateTime.now())}.pdf";

      await shareBytes(
        bytes: bytes,
        filename: filename,
        mimeType: 'application/pdf',
      );
      AppSnackbar().show(
        title: 'Success',
        message: 'PDF report generated successfully',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to generate PDF: $e',
        type: SnackType.error,
      );
    } finally {
      exportingPdf.value = false;
    }
  }
}
