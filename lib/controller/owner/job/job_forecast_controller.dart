import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/model/MonthForecastModel.dart';
import 'package:day_done/model/job_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

enum JobViewFilter { all, scheduled, completed, waiting }

// Alias for backwards compatibility
typedef MonthlyForecastData = MonthForecastModel;

class JobForecastController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  RxList<JobModel> allJobs = <JobModel>[].obs;
  RxBool isLoading = true.obs;
  RxInt selectedYear = DateTime.now().year.obs;
  Rx<JobViewFilter> viewFilter = JobViewFilter.all.obs;

  // Reactively computed monthly data
  RxList<MonthForecastModel> filteredMonths = <MonthForecastModel>[].obs;

  // Expanded and Filter State
  RxSet<String> expandedMonths = <String>{}.obs;
  Rx<DateTime?> selectedDayFilter = Rx<DateTime?>(null);
  RxList<String> selectedPaymentMethods = <String>[].obs;

  final List<String> availablePaymentMethods = [
    'Cash',
    'Bank Transfer',
    'Card',
    'Other',
  ];

  int get currentYear => DateTime.now().year;
  int get currentMonth => DateTime.now().month;

  final List<String> monthNames = [
    "January",
    "February",
    "March",
    "April",
    "May",
    "June",
    "July",
    "August",
    "September",
    "October",
    "November",
    "December",
  ];

  @override
  void onInit() {
    super.onInit();
    listenToJobs();

    // Recalculate monthly data when jobs, year, filter, day filter, or payment methods change
    everAll([
      allJobs,
      selectedYear,
      viewFilter,
      selectedDayFilter,
      selectedPaymentMethods,
    ], (_) => _calculateMonthlyData());
  }

  void listenToJobs() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) {
      isLoading.value = false;
      return;
    }

    _firestore
        .collection('jobs')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen(
          (snapshot) {
            allJobs.value = snapshot.docs
                .map((doc) => JobModel.fromFirestore(doc))
                .toList();
            isLoading.value = false;
          },
          onError: (error) {
            debugPrint("Error fetching jobs for forecast: $error");
            isLoading.value = false;
          },
        );
  }

  void _calculateMonthlyData() {
    final filtered = _getFilteredJobs();
    final List<MonthForecastModel> months = [];

    for (int i = 0; i < 12; i++) {
      final monthJobs = filtered.where((job) {
        if (job.scheduledAt == null) return false;
        if (job.scheduledAt!.year != selectedYear.value ||
            job.scheduledAt!.month != (i + 1))
          return false;

        // Apply Day Filter
        if (selectedDayFilter.value != null) {
          final targetDay = selectedDayFilter.value!;
          if (job.scheduledAt!.year != targetDay.year ||
              job.scheduledAt!.month != targetDay.month ||
              job.scheduledAt!.day != targetDay.day) {
            return false;
          }
        }

        // Apply Payment Method Filter
        if (selectedPaymentMethods.isNotEmpty) {
          final pRecords = job.paymentRecords ?? [];
          bool hasMatchingMethod = false;
          for (var record in pRecords) {
            if (record is Map) {
              final method = (record['method'] ?? record['paymentMethod'] ?? '')
                  .toString()
                  .toLowerCase();
              for (var selected in selectedPaymentMethods) {
                if (method.contains(selected.toLowerCase())) {
                  hasMatchingMethod = true;
                  break;
                }
              }
            }
          }
          if (!hasMatchingMethod) return false;
        }

        return true;
      }).toList();

      // Sort jobs by date
      monthJobs.sort(
        (a, b) => (a.scheduledAt ?? DateTime.now()).compareTo(
          b.scheduledAt ?? DateTime.now(),
        ),
      );

      double totalRevenue = monthJobs.fold(
        0.0,
        (sum, job) => sum + job.totalAmount,
      );

      months.add(
        MonthForecastModel(
          month: monthNames[i],
          revenue: totalRevenue,
          isCurrent:
              selectedYear.value == currentYear && (i + 1) == currentMonth,
          jobs: monthJobs,
        ),
      );
    }

    filteredMonths.value = months;
  }

  void toggleMonthExpansion(String monthName) {
    if (expandedMonths.contains(monthName)) {
      expandedMonths.remove(monthName);
    } else {
      expandedMonths.add(monthName);
    }
  }

  void togglePaymentMethod(String method) {
    if (selectedPaymentMethods.contains(method)) {
      selectedPaymentMethods.remove(method);
    } else {
      selectedPaymentMethods.add(method);
    }
  }

  void clearFilters() {
    selectedDayFilter.value = null;
    selectedPaymentMethods.clear();
  }

  List<JobModel> _getFilteredJobs() {
    switch (viewFilter.value) {
      case JobViewFilter.scheduled:
        return allJobs
            .where(
              (job) => job.status == 'scheduled' || job.status == 'in_progress',
            )
            .toList();
      case JobViewFilter.completed:
        return allJobs.where((job) => job.status == 'completed').toList();
      case JobViewFilter.waiting:
        return allJobs
            .where(
              (job) => job.status == 'waiting' || job.status == 'cancelled',
            )
            .toList();
      case JobViewFilter.all:
      default:
        return allJobs
            .where(
              (job) => [
                'scheduled',
                'in_progress',
                'completed',
                'waiting',
                'cancelled',
              ].contains(job.status),
            )
            .toList();
    }
  }

  double get yearTotalRevenue =>
      filteredMonths.fold(0.0, (sum, m) => sum + m.revenue);

  int get yearJobCount =>
      filteredMonths.fold(0, (sum, m) => sum + m.jobs.length);

  double get averageJobValue =>
      yearJobCount > 0 ? yearTotalRevenue / yearJobCount : 0.0;

  void previousYear() {
    selectedYear.value--;
  }

  void nextYear() {
    selectedYear.value++;
  }

  void changeYear(int year) {
    selectedYear.value = year;
  }

  void changeFilter(JobViewFilter filter) {
    viewFilter.value = filter;
  }
}
