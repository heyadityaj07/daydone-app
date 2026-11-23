import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/model/site_visit_model.dart';

Future<HomeJobModel> loadSiteVisitScheduleIfMissing(
  FirebaseFirestore firestore,
  HomeJobModel job,
) async {
  final currentDate = job.effectiveScheduledDate;
  final hasTime =
      currentDate != null &&
      (currentDate.hour != 0 ||
          currentDate.minute != 0 ||
          currentDate.second != 0);
  if (!job.isSiteVisit ||
      (currentDate != null && (job.noTimeRequired || hasTime))) {
    return job;
  }

  final siteVisitId = job.siteVisitId;
  DocumentSnapshot<Map<String, dynamic>>? visitDoc;
  if (siteVisitId != null && siteVisitId.isNotEmpty) {
    visitDoc = await firestore.collection('siteVisits').doc(siteVisitId).get();
  }

  if (visitDoc?.exists != true) {
    final byJobCard = await firestore
        .collection('siteVisits')
        .where('jobCardId', isEqualTo: job.id)
        .limit(1)
        .get();
    if (byJobCard.docs.isNotEmpty) {
      visitDoc = byJobCard.docs.first;
    }
  }

  if (visitDoc?.exists != true) {
    final byJobId = await firestore
        .collection('siteVisits')
        .where('jobId', isEqualTo: job.id)
        .limit(1)
        .get();
    if (byJobId.docs.isNotEmpty) {
      visitDoc = byJobId.docs.first;
    }
  }

  final resolvedVisitDoc = visitDoc;
  if (resolvedVisitDoc == null || !resolvedVisitDoc.exists) return job;

  final visit = SiteVisit.fromFirestore(resolvedVisitDoc);
  if (visit.scheduledAt == null) return job;
  final visitData = resolvedVisitDoc.data() ?? const <String, dynamic>{};

  return job.copyWith(
    siteVisitDate: visit.scheduledAt,
    noTimeRequired: visit.noTimeRequired,
    scheduledTime:
        (visitData['scheduledTime'] ?? visitData['time'])?.toString() ?? '',
  );
}
