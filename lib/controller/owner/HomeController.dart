import 'package:day_done/model/collectible.dart';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/controller/owner/job/first_job_modal_controller.dart';
import 'package:day_done/model/dashboard_metrics.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/views/user-customer/bottomsheet/add_new_customer.dart';
import 'package:day_done/views/user-employee/bottomsheet/add_employee_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../interactive_tour_controller.dart';

class HomeController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  var selectedFilter = 'Last 30 Days'.obs;
  var bottomIndex = 0.obs;
  var greeting = ''.obs;
  var userName = 'User'.obs;
  var isLoading = false.obs;

  var metrics = DashboardMetrics.empty().obs;
  var comparison = DashboardComparison.empty().obs;
  var todayJobs = <HomeJobModel>[].obs;
  var upcomingJobs = <HomeJobModel>[].obs;
  var allUpcomingJobs = <HomeJobModel>[].obs; // Full list for "View all" screen
  var allJobs = <HomeJobModel>[].obs; // Store all jobs for local filtering

  var subscriptionPlan = 'Free'.obs;
  var nextBillingDate = Rx<DateTime?>(null);
  var smsCreditsRemaining = 0.obs;
  var smsCreditsTotal = 500.obs;

  Timer? _timer;
  Timer? _metricsDebounceTimer;
  StreamSubscription? _jobsSubscription;
  StreamSubscription? _tenantSubscription;
  StreamSubscription? _authSubscription;
  int _metricsRequestId = 0;

  /// The four period tiles (jobs completed, revenue, quotes) come from a
  /// Cloud Function. Until it answers for the selected period they have no
  /// real value, so the screen shows a placeholder instead of stale numbers.
  final RxBool cloudMetricsLoading = true.obs;
  final RxBool cloudMetricsFailed = false.obs;
  String? _loadedPeriodKey;

  @override
  void onInit() {
    super.onInit();
    Get.put(InteractiveTourController());
    updateGreeting();
    _loadUserName();
    ever(selectedFilter, (_) => _calculateMetrics());
    _startWhenReady();
    _timer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => updateGreeting(),
    );

    // Show first-job onboarding modal to new users (after a short delay
    // to let the home screen settle first).
    Future.delayed(const Duration(milliseconds: 800), () {
      final role = AppPreferences.getRole()?.toLowerCase();
      if (role != 'owner') return; // Only show for owners

      if (Get.isRegistered<FirstJobModalController>()) {
        Get.find<FirstJobModalController>().checkAndShow(
          onJobCreated: () {
            // Re-fetch jobs so the new example job appears immediately
            fetchDashboardData();
          },
        );
      }
    });
  }

  /// Starts listeners when BOTH session preferences AND Firebase auth are ready.
  /// Preferences are saved before navigation, auth propagation may lag slightly.
  void _startWhenReady() {
    final String tenantId = AppPreferences.getTenantId() ?? '';
    final String userId = AppPreferences.getUserId() ?? '';

    debugPrint(
      'HomeController: _startWhenReady - tenantId: "$tenantId", userId: "$userId"',
    );

    // 1. If we have everything, start immediately
    if (tenantId.isNotEmpty && _auth.currentUser != null) {
      _startJobsListener();
      return;
    }

    // 2. If we are missing info, we need to wait
    isLoading.value = true;

    if (_auth.currentUser == null) {
      _waitForAuthState();
    } else if (tenantId.isEmpty) {
      // If we have auth but no tenantId, we might need to fetch it from Firestore
      _fetchTenantIdAndStart();
    } else {
      // Fallback
      _startJobsListener();
    }
  }

  void _fetchTenantIdAndStart() async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        isLoading.value = false;
        return;
      }
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        final tid = doc.data()?['tenantId'] as String?;
        if (tid != null && tid.isNotEmpty) {
          await AppPreferences.setTenantId(tid);
          _startJobsListener();
          return;
        }
      }
    } catch (e) {
      debugPrint("HomeController: Error fetching tenantId: $e");
    }
    isLoading.value = false;
  }

  void _waitForAuthState() {
    _authSubscription?.cancel();
    _authSubscription = _auth.authStateChanges().listen((user) {
      if (user != null) {
        _authSubscription?.cancel();
        _authSubscription = null;

        final tenantId = AppPreferences.getTenantId() ?? '';
        if (tenantId.isEmpty) {
          _fetchTenantIdAndStart();
        } else {
          _startJobsListener();
        }
      }
    });

    // Safety timeout: 5 seconds is enough for auth propagation
    Future.delayed(const Duration(seconds: 5), () {
      if (isLoading.value && _authSubscription != null) {
        _authSubscription?.cancel();
        _authSubscription = null;
        isLoading.value = false;
        debugPrint('HomeController: Timed out waiting for auth state.');
      }
    });
  }

  @override
  void onClose() {
    _timer?.cancel();
    _metricsDebounceTimer?.cancel();
    _metricsRequestId++;
    _jobsSubscription?.cancel();
    _tenantSubscription?.cancel();
    _authSubscription?.cancel();
    super.onClose();
  }

  String formatDate(DateTime? date, {bool noTime = false}) {
    if (date == null) return "Unknown date";
    if (noTime) {
      return "${date.day}/${date.month}";
    }
    // Simplified formatting for brevity
    return "${date.day}/${date.month} ${date.hour}:${date.minute.toString().padLeft(2, '0')}";
  }

  // Set up the real-time Firestore listener.
  // Called only after auth is confirmed by _startWhenReady().
  void _startJobsListener() {
    final String tenantId = AppPreferences.getTenantId() ?? '';
    if (tenantId.isEmpty) {
      debugPrint("HomeController: tenantId is empty, cannot start listener.");
      isLoading.value = false;
      return;
    }

    isLoading.value = true;
    _jobsSubscription?.cancel();

    _jobsSubscription = _db
        .collection("jobs")
        .where("tenantId", isEqualTo: tenantId)
        .snapshots()
        .listen(
          (snapshot) {
            final List<HomeJobModel> jobs = [];
            for (var doc in snapshot.docs) {
              try {
                jobs.add(HomeJobModel.fromFirestore(doc));
              } catch (e) {
                debugPrint("Error parsing job ${doc.id}: $e");
              }
            }
            allJobs.value = jobs;
            _calculateMetrics(debounceCloudFetch: true);
            isLoading.value = false;
          },
          onError: (e) {
            isLoading.value = false;
            _handleFirestoreError(e);
          },
        );

    _tenantSubscription?.cancel();
    _tenantSubscription = _db
        .collection('tenants')
        .doc(tenantId)
        .snapshots()
        .listen((docSnap) {
          if (docSnap.exists) {
            final data = docSnap.data();
            if (data != null) {
              subscriptionPlan.value = data['planType'] ?? 'Free';

              var billingRaw =
                  data['expiresAt'] ??
                  data['nextBillingDate'] ??
                  data['nextBilling'];
              if (billingRaw is Timestamp) {
                nextBillingDate.value = billingRaw.toDate();
              } else if (billingRaw is String) {
                nextBillingDate.value = DateTime.tryParse(billingRaw);
              }

              smsCreditsRemaining.value = data['credits'] ?? 0;
            }
          }
        });

    // Safety timeout: If no data after 10 seconds, stop loading
    Future.delayed(const Duration(seconds: 10), () {
      if (isLoading.value) {
        isLoading.value = false;
      }
    });
  }

  void _handleFirestoreError(dynamic e) {
    final errorString = e.toString().toLowerCase();
    if (errorString.contains('permission-denied') ||
        errorString.contains('permission_denied')) {
      _forceLogout();
    } else {
      AppSnackbar().show(
        title: 'Error',
        message: 'Listener failed: $e',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    }
  }

  void _forceLogout() async {
    await FirebaseAuth.instance.signOut();
    await AppPreferences.clearUserSession();
    Get.offAllNamed(Routes.signIn);
    AppSnackbar().show(
      title: "Session Expired",
      message: "Your session has expired. Please log in again.",
      type: SnackType.warning,
    );
  }

  DateTime startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  DateTime endOfDay(DateTime date) => DateTime(
    date.year,
    date.month,
    date.day + 1,
  ).subtract(const Duration(milliseconds: 1));

  Future<Map<String, dynamic>> _fetchCloudMetrics(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final HttpsCallable callable = FirebaseFunctions.instance.httpsCallable(
      'getDashboardMetrics',
    );
    final HttpsCallableResult result = await callable.call({
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
    });

    final data = Map<String, dynamic>.from(result.data as Map);
    return {
      'jobsCompleted': (data['jobsCompleted'] as num?)?.toInt() ?? 0,
      'quotesSent': (data['quotesSent'] as num?)?.toInt() ?? 0,
      'quotesAccepted':
          (data['quotesAccepted'] as num?)?.toInt() ??
          (data['quoteAccepted'] as num?)?.toInt() ??
          0,
      'revenueInvoiced': (data['revenueInvoiced'] as num?)?.toDouble() ?? 0.0,
    };
  }

  /// Same payment statuses as the web dashboard and the Debt List, so Overdue
  /// and Upcoming can never exceed Pending Payments.
  bool _isOutstandingPayment(HomeJobModel job) {
    final status = job.paymentStatus.trim().toLowerCase();
    return status == 'pending' || status == 'partial' || status == 'overdue';
  }

  // Local dashboard data is updated immediately; cloud-backed KPIs are refreshed
  // separately so a slow callable does not delay the rest of the dashboard.
  void _calculateMetrics({bool debounceCloudFetch = false}) {
    final requestId = ++_metricsRequestId;
    final now = DateTime.now();
    final todayStart = startOfDay(now);
    final todayEnd = endOfDay(now);

    // 1. Filter Today's Jobs
    var todayList = allJobs.where((job) {
      if (job.scheduledAt == null) return false;
      return job.scheduledAt?.isAfter(
                todayStart.subtract(const Duration(milliseconds: 1)),
              ) ==
              true &&
          job.scheduledAt?.isBefore(
                todayEnd.add(const Duration(milliseconds: 1)),
              ) ==
              true;
    }).toList();
    todayList.sort(
      (a, b) => a.scheduledAt?.compareTo(b.scheduledAt ?? DateTime(0)) ?? 0,
    );
    todayJobs.value = todayList;

    // 2. Filter Upcoming Jobs (from today onwards, excluding completed)
    var upcomingList = allJobs.where((job) {
      if (job.scheduledAt == null || job.status.toLowerCase() == 'completed')
        return false;
      return job.scheduledAt?.isAfter(
            todayStart.subtract(const Duration(milliseconds: 1)),
          ) ==
          true;
    }).toList();
    upcomingList.sort(
      (a, b) => a.scheduledAt?.compareTo(b.scheduledAt ?? DateTime(0)) ?? 0,
    );
    allUpcomingJobs.value = upcomingList;
    upcomingJobs.value = upcomingList.take(5).toList();

    // Overall Status Metric 1: Pending Payments (Total outstanding from ALL jobs)
    double pendingPayments = 0.0;
    for (var job in allJobs) {
      // Future work (e.g. recurring jobs) is not owed yet; matches the Debt List.
      if (_isOutstandingPayment(job) &&
          job.collectibleDue > 0 &&
          isDueForDebtListFields(
            status: job.status,
            awaitingDeposit: job.awaitingDeposit,
            scheduledAt: job.scheduledAt,
          )) {
        pendingPayments += job.collectibleDue;
      }
    }

    // Overall Status Metric 2: Jobs Pending (awaiting completion, all dates)
    // Matches the web dashboard: every pending/scheduled job, site visits excluded.
    int jobsPendingCount = allJobs.where((job) {
      final status = job.status.toLowerCase();
      return (status == 'pending' || status == 'scheduled') && !job.isSiteVisit;
    }).length;

    // Jobs scheduled for TODAY (the Today card on the home screen).
    final int jobsScheduledToday = todayList
        .where((job) => job.status.toLowerCase() == 'scheduled')
        .length;

    // Expected Amount (Jobs scheduled for TODAY)
    double expectedAmount = todayList
        .where((job) => job.status.toLowerCase() == 'scheduled')
        .fold(0.0, (sum, job) => sum + job.totalAmount);

    // Paid Today
    double paidToday = _calculatePayments(allJobs, todayStart, todayEnd);

    // Overdue Amount (Scheduled before today and not fully paid)
    double overdueAmount = allJobs
        .where((job) {
          if (job.scheduledAt == null ||
              !_isOutstandingPayment(job) ||
              job.status.toLowerCase() == 'cancelled')
            return false;
          return job.scheduledAt?.isBefore(todayStart) == true;
        })
        .fold(0.0, (sum, job) => sum + job.collectibleDue);

    // Upcoming Payments (Jobs scheduled strictly after today)
    double upcomingPayments = allJobs
        .where((job) {
          if (job.scheduledAt == null ||
              job.status.toLowerCase() == 'cancelled' ||
              !_isOutstandingPayment(job)) {
            return false;
          }
          return job.scheduledAt?.isAfter(todayEnd) == true;
        })
        .fold(0.0, (sum, job) => sum + job.collectibleDue);

    final existingMetrics = metrics.value;
    metrics.value = DashboardMetrics(
      jobsCompleted: existingMetrics.jobsCompleted,
      revenueInvoiced: existingMetrics.revenueInvoiced,
      quotesSent: existingMetrics.quotesSent,
      quotesAccepted: existingMetrics.quotesAccepted,
      pendingPayments: pendingPayments,
      jobsPending: jobsPendingCount,
      jobsScheduledToday: jobsScheduledToday,
      paidToday: paidToday,
      overdueAmount: overdueAmount,
      totalSalesExpected: expectedAmount,
      upcomingPayments: upcomingPayments,
    );

    final range = _getDateRange(selectedFilter.value);
    final startDate = range['start'] ?? todayStart;
    final endDate = range['end'] ?? todayEnd;

    final periodKey =
        '${startDate.toIso8601String()}|${endDate.toIso8601String()}';
    // A different period (or the first load) must not show the old numbers.
    // Live refreshes of the same period keep the current values on screen.
    if (periodKey != _loadedPeriodKey) {
      cloudMetricsLoading.value = true;
      cloudMetricsFailed.value = false;
    }

    final periodDuration = endDate.difference(startDate);
    final prevStartDate = startOfDay(startDate.subtract(periodDuration));
    final prevEndDate = endOfDay(
      startDate.subtract(const Duration(milliseconds: 1)),
    );

    _metricsDebounceTimer?.cancel();
    if (debounceCloudFetch) {
      _metricsDebounceTimer = Timer(const Duration(milliseconds: 250), () {
        _loadCloudMetrics(
          requestId,
          periodKey,
          startDate,
          endDate,
          prevStartDate,
          prevEndDate,
        );
      });
    } else {
      _loadCloudMetrics(
        requestId,
        periodKey,
        startDate,
        endDate,
        prevStartDate,
        prevEndDate,
      );
    }
  }

  Future<void> _loadCloudMetrics(
    int requestId,
    String periodKey,
    DateTime startDate,
    DateTime endDate,
    DateTime prevStartDate,
    DateTime prevEndDate,
  ) async {
    try {
      final results = await Future.wait([
        _fetchCloudMetrics(startDate, endDate),
        _fetchCloudMetrics(prevStartDate, prevEndDate),
      ]);
      if (requestId != _metricsRequestId) return;

      final currentCloud = results[0];
      final prevCloud = results[1];

      final currentJobsCompletedCount = currentCloud['jobsCompleted'] as int;
      final currentRevenueInvoiced = currentCloud['revenueInvoiced'] as double;
      final currentQuotesSentCount = currentCloud['quotesSent'] as int;
      final currentQuotesAcceptedCount = currentCloud['quotesAccepted'] as int;

      final prevJobsCompletedCount = prevCloud['jobsCompleted'] as int;
      final prevRevenueInvoiced = prevCloud['revenueInvoiced'] as double;
      final prevQuotesSentCount = prevCloud['quotesSent'] as int;
      final prevQuotesAcceptedCount = prevCloud['quotesAccepted'] as int;
      final currentMetrics = metrics.value;

      metrics.value = DashboardMetrics(
        jobsCompleted: currentJobsCompletedCount,
        revenueInvoiced: currentRevenueInvoiced,
        quotesSent: currentQuotesSentCount,
        quotesAccepted: currentQuotesAcceptedCount,
        pendingPayments: currentMetrics.pendingPayments,
        jobsPending: currentMetrics.jobsPending,
        jobsScheduledToday: currentMetrics.jobsScheduledToday,
        paidToday: currentMetrics.paidToday,
        overdueAmount: currentMetrics.overdueAmount,
        totalSalesExpected: currentMetrics.totalSalesExpected,
        upcomingPayments: currentMetrics.upcomingPayments,
      );

      comparison.value = DashboardComparison(
        jobsCompleted: MetricChange(
          change: _calculateChange(
            currentJobsCompletedCount.toDouble(),
            prevJobsCompletedCount.toDouble(),
          ),
          previousValue: prevJobsCompletedCount.toDouble(),
        ),
        revenueInvoiced: MetricChange(
          change: _calculateChange(currentRevenueInvoiced, prevRevenueInvoiced),
          previousValue: prevRevenueInvoiced,
        ),
        quotesSent: MetricChange(
          change: _calculateChange(
            currentQuotesSentCount.toDouble(),
            prevQuotesSentCount.toDouble(),
          ),
          previousValue: prevQuotesSentCount.toDouble(),
        ),
        quotesAccepted: MetricChange(
          change: _calculateChange(
            currentQuotesAcceptedCount.toDouble(),
            prevQuotesAcceptedCount.toDouble(),
          ),
          previousValue: prevQuotesAcceptedCount.toDouble(),
        ),
      );
      _loadedPeriodKey = periodKey;
      cloudMetricsFailed.value = false;
      cloudMetricsLoading.value = false;
    } catch (e) {
      debugPrint("Error calling getDashboardMetrics Cloud Function: $e");
      if (requestId == _metricsRequestId && periodKey != _loadedPeriodKey) {
        cloudMetricsFailed.value = true;
        cloudMetricsLoading.value = false;
      }
    }
  }

  double _calculatePayments(
    List<HomeJobModel> jobs,
    DateTime start,
    DateTime end,
  ) {
    return jobs.fold(0.0, (sum, job) {
      if (job.paymentRecords != null) {
        return sum +
            (job.paymentRecords as List)
                .where((record) {
                  DateTime pDate = (record['createdAt'] is Timestamp)
                      ? (record['createdAt'] as Timestamp).toDate()
                      : DateTime.tryParse(
                              record['createdAt']?.toString() ?? '',
                            ) ??
                            DateTime(0);
                  final status =
                      record['status']?.toString().toLowerCase() ?? '';
                  return pDate.isAfter(
                        start.subtract(const Duration(seconds: 1)),
                      ) &&
                      pDate.isBefore(end.add(const Duration(seconds: 1))) &&
                      (status == 'succeeded' || status == 'verified');
                })
                .fold(
                  0.0,
                  (pSum, record) => pSum + (record['amount'] ?? 0).toDouble(),
                );
      }
      return sum;
    });
  }

  double _calculateChange(double current, double previous) {
    if (previous == 0) return current > 0 ? 100 : 0;
    return ((current - previous) / previous) * 100;
  }

  Map<String, DateTime> _getDateRange(String filter) {
    final now = DateTime.now();
    DateTime start;
    DateTime end;

    switch (filter) {
      case 'Today':
        start = startOfDay(now);
        end = endOfDay(now);
        break;
      case 'Yesterday':
        start = startOfDay(now.subtract(const Duration(days: 1)));
        end = endOfDay(now.subtract(const Duration(days: 1)));
        break;
      case 'Last 7 Days':
        start = startOfDay(now.subtract(const Duration(days: 6)));
        end = endOfDay(now);
        break;
      case 'This Month':
        start = startOfDay(DateTime(now.year, now.month, 1));
        end = endOfDay(DateTime(now.year, now.month + 1, 0));
        break;
      case 'Last Month':
        start = startOfDay(DateTime(now.year, now.month - 1, 1));
        end = endOfDay(DateTime(now.year, now.month, 0));
        break;
      case 'Last 30 Days':
        start = startOfDay(now.subtract(const Duration(days: 29)));
        end = endOfDay(now);
        break;
      case 'Last 3 Months':
        start = startOfDay(DateTime(now.year, now.month - 3, now.day));
        end = endOfDay(now);
        break;
      case 'Last 6 Months':
        start = startOfDay(DateTime(now.year, now.month - 6, now.day));
        end = endOfDay(now);
        break;
      case 'This Year':
        start = startOfDay(DateTime(now.year, 1, 1));
        end = endOfDay(DateTime(now.year, 12, 31));
        break;
      case 'Last Year':
        start = startOfDay(DateTime(now.year - 1, 1, 1));
        end = endOfDay(DateTime(now.year - 1, 12, 31));
        break;
      default:
        start = startOfDay(now);
        end = endOfDay(now);
    }
    return {'start': start, 'end': end};
  }

  void changeFilter(String value) {
    selectedFilter.value = value;
  }

  void changeBottomNav(int index) {
    bottomIndex.value = index;
  }

  void updateGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      greeting.value = "Good morning,";
    } else if (hour >= 12 && hour < 17) {
      greeting.value = "Good afternoon,";
    } else if (hour >= 17 && hour < 21) {
      greeting.value = "Good evening,";
    } else {
      greeting.value = "Good night,";
    }
  }

  void _loadUserName() async {
    // 1. Load from preferences immediately
    userName.value = AppPreferences.getDisplayName() ?? 'User';

    // 2. Refresh from Firestore for fresh data
    try {
      String? uid = AppPreferences.getUserId();
      if (uid == null || uid.isEmpty) return;

      final userDoc = await _db.collection('users').doc(uid).get();
      if (userDoc.exists) {
        String? firestoreName =
            userDoc.data()?['fullName'] ?? userDoc.data()?['name'];
        if (firestoreName != null && firestoreName.trim().isNotEmpty) {
          userName.value = firestoreName;
          await AppPreferences.setDisplayName(firestoreName);
        }
      }
    } catch (e) {
      debugPrint("Error loading user name: $e");
    }
  }

  // Quick Action Navigations
  void navigateToAddJob() {
    Get.toNamed(Routes.addJob);
  }

  void navigateToAddCustomer() {
    Get.bottomSheet(
      AddNewCustomerDialog(),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  void navigateToInviteEmployee() {
    Get.bottomSheet(AddEmployeeScreen(), isScrollControlled: true);
  }

  void navigateToBuySMS() {
    Get.toNamed(Routes.smscredit);
  }

  void navigateToUpcomingJobs() {
    Get.toNamed(Routes.upcomingJobs);
  }

  // Kept for backward compatibility if needed, but it's now internal
  Future<void> fetchDashboardData() async {
    _startJobsListener();
  }
}
