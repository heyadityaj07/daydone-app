import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

class JobReportingCardsController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ── Observables ──────────────────────────────────────────────────────────
  final RxList<Map<String, dynamic>> cards = <Map<String, dynamic>>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isDeleting = false.obs;
  final RxString searchQuery = ''.obs;
  final Rxn<DateTime> filterFrom = Rxn<DateTime>();
  final Rxn<DateTime> filterTo = Rxn<DateTime>();
  final RxBool showFilters = false.obs;

  StreamSubscription? _subscription;

  // ── Role helpers ─────────────────────────────────────────────────────────
  String get _currentUid => _auth.currentUser?.uid ?? '';

  bool get isEmployee {
    final prefs = AppPreferences.getRole();
    return prefs == 'employee';
  }

  // ── Lifecycle ────────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    _listenToCards();
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }

  void _listenToCards() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) {
      isLoading.value = false;
      return;
    }

    final q = _firestore
        .collection('jobReportingCards')
        .where('tenantId', isEqualTo: tenantId);

    _subscription = q.snapshots().listen(
      (snapshot) {
        List<Map<String, dynamic>> fetched = snapshot.docs.map((doc) {
          return <String, dynamic>{'id': doc.id, ...doc.data()};
        }).toList();

        // Sort by createdAt desc
        fetched.sort((a, b) {
          final dateA = _toDateTime(a['createdAt']);
          final dateB = _toDateTime(b['createdAt']);
          return (dateB ?? DateTime(0)).compareTo(dateA ?? DateTime(0));
        });

        // Filter for employees — only their assigned cards
        if (isEmployee) {
          final uid = _currentUid;
          fetched = fetched.where((card) {
            final ids = (card['engineerIds'] as List?)?.cast<String>() ??
                [card['engineerId'] as String?].whereType<String>().toList();
            return ids.contains(uid);
          }).toList();
        }

        cards.assignAll(fetched);
        isLoading.value = false;
      },
      onError: (error) {
        isLoading.value = false;
        AppSnackbar().show(
          title: 'Error',
          message: 'Failed to load job reporting cards',
          type: SnackType.error,
        );
      },
    );
  }

  // ── Computed ─────────────────────────────────────────────────────────────
  List<Map<String, dynamic>> get filteredCards {
    return cards.where((card) {
      // Search filter
      if (searchQuery.value.isNotEmpty) {
        final q = searchQuery.value.toLowerCase();
        final formData = card['formData'] as Map? ?? {};
        final engineerNames =
            (card['engineerNames'] as List?)?.cast<String>() ?? [];
        final matches =
            (formData['jobRef'] as String? ?? '').toLowerCase().contains(q) ||
                (formData['uniqueJobNumber'] as String? ?? '')
                    .toLowerCase()
                    .contains(q) ||
                (formData['jobNumber'] as String? ?? '')
                    .toLowerCase()
                    .contains(q) ||
                (card['customerName'] as String? ?? '')
                    .toLowerCase()
                    .contains(q) ||
                (card['customerAddress'] as String? ?? '')
                    .toLowerCase()
                    .contains(q) ||
                (card['engineerName'] as String? ?? '')
                    .toLowerCase()
                    .contains(q) ||
                engineerNames.join(' ').toLowerCase().contains(q);
        if (!matches) return false;
      }

      // Date filter
      final createdAt = _toDateTime(card['createdAt']);
      if (filterFrom.value != null) {
        if (createdAt == null || createdAt.isBefore(filterFrom.value!)) {
          return false;
        }
      }
      if (filterTo.value != null) {
        final endOfDay = DateTime(
          filterTo.value!.year,
          filterTo.value!.month,
          filterTo.value!.day,
          23,
          59,
          59,
        );
        if (createdAt == null || createdAt.isAfter(endOfDay)) return false;
      }

      return true;
    }).toList();
  }

  int get totalCards => cards.length;
  int get draftCards =>
      cards.where((c) => c['isDraft'] != false).length;

  bool get hasActiveFilters =>
      filterFrom.value != null || filterTo.value != null;

  // ── Actions ──────────────────────────────────────────────────────────────
  void setSearch(String value) => searchQuery.value = value;

  void setFilterFrom(DateTime? d) => filterFrom.value = d;
  void setFilterTo(DateTime? d) => filterTo.value = d;

  void clearFilters() {
    filterFrom.value = null;
    filterTo.value = null;
    searchQuery.value = '';
  }

  void toggleFilters() => showFilters.value = !showFilters.value;

  Future<void> deleteCard(String id) async {
    isDeleting.value = true;
    try {
      await _firestore.collection('jobReportingCards').doc(id).delete();
      AppSnackbar().show(
        title: 'Deleted',
        message: 'Job Reporting Card deleted successfully',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete card',
        type: SnackType.error,
      );
    } finally {
      isDeleting.value = false;
    }
  }

  Future<void> viewCard(String id) async {
    Get.toNamed(Routes.viewJobReportingCard, arguments: {'cardId': id});
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      return parsed;
    }
    return null;
  }

  String formatDate(dynamic dateObj) {
    final d = _toDateTime(dateObj);
    if (d == null) return '—';
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]} ${d.year}';
  }

  List<String> engineerNames(Map<String, dynamic> card) {
    final names = (card['engineerNames'] as List?)?.cast<String>() ??
        [card['engineerName'] as String?].whereType<String>().toList();
    return names;
  }

  String jobRef(Map<String, dynamic> card) {
    final formData = card['formData'] as Map? ?? {};
    return (formData['jobRef'] as String?)?.isNotEmpty == true
        ? formData['jobRef']
        : (formData['uniqueJobNumber'] as String?)?.isNotEmpty == true
            ? formData['uniqueJobNumber']
            : (formData['jobNumber'] as String?)?.isNotEmpty == true
                ? formData['jobNumber']
                : 'N/A';
  }
}
