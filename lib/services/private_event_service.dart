/// Reads and writes `privateEvents`, and the checks run before scheduling work.
/// Mirrors the web's `services/privateEventService.js`.
library;

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/model/private_event.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:flutter/foundation.dart';

class PrivateEventService {
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> get _events =>
      _db.collection('privateEvents');

  static List<PrivateEvent> _map(QuerySnapshot<Map<String, dynamic>> snap) =>
      snap.docs
          .map((d) => PrivateEvent.fromMap(d.id, d.data()))
          .whereType<PrivateEvent>()
          .toList();

  static Query<Map<String, dynamic>> _tenant(String tenantId) =>
      _events.where('tenantId', isEqualTo: tenantId);

  // Staff may not read other people's personal events, so the rules reject the
  // whole-tenant query for them. These two cover everything they can see.
  static List<Query<Map<String, dynamic>>> _staff(
    String tenantId,
    String uid,
  ) => [
    _tenant(tenantId).where('scope', isEqualTo: 'business'),
    _tenant(tenantId).where('createdBy', isEqualTo: uid),
  ];

  static List<PrivateEvent> _merge(Iterable<List<PrivateEvent>> lists) => {
    for (final list in lists)
      for (final event in list) event.id: event,
  }.values.toList();

  static bool _denied(Object e) =>
      e is FirebaseException && e.code == 'permission-denied';

  /// Live events this user may see. Returns the function that stops listening.
  static void Function() listen(
    String tenantId,
    void Function(List<PrivateEvent>) onData,
  ) {
    final subs = <StreamSubscription<Object?>>[];
    var stopped = false;
    void report(Object e) => debugPrint('Error listening to privateEvents: $e');

    subs.add(
      _tenant(tenantId).snapshots().listen(
        (snap) => onData(_map(snap)),
        onError: (Object e) {
          final uid = AppPreferences.getUserId();
          if (stopped || !_denied(e) || uid == null) return report(e);
          final results = <List<PrivateEvent>>[[], []];
          final queries = _staff(tenantId, uid);
          for (var i = 0; i < queries.length; i++) {
            subs.add(
              queries[i].snapshots().listen((snap) {
                results[i] = _map(snap);
                onData(_merge(results));
              }, onError: report),
            );
          }
        },
      ),
    );
    return () {
      stopped = true;
      for (final sub in subs) {
        sub.cancel();
      }
    };
  }

  static Future<List<PrivateEvent>> fetch(String tenantId) async {
    try {
      return _map(await _tenant(tenantId).get());
    } catch (e) {
      final uid = AppPreferences.getUserId();
      if (!_denied(e) || uid == null) rethrow;
      final snaps = await Future.wait(
        _staff(tenantId, uid).map((q) => q.get()),
      );
      return _merge(snaps.map(_map));
    }
  }

  static Future<void> save(PrivateEvent event) async {
    final data = {...event.toMap(), 'updatedAt': FieldValue.serverTimestamp()};
    if (event.id.isEmpty) {
      await _events.add({...data, 'createdAt': FieldValue.serverTimestamp()});
    } else {
      await _events.doc(event.id).update(data);
    }
  }

  static Future<void> delete(String id) => _events.doc(id).delete();

  /// Open jobs and site visits [event] would overlap, for "Allow Anyway".
  static Future<List<Map<String, dynamic>>> jobsOverlapping(
    PrivateEvent event,
  ) async {
    final results = await Future.wait([
      _db.collection('jobs').where('tenantId', isEqualTo: event.tenantId).get(),
      _db
          .collection('siteVisits')
          .where('tenantId', isEqualTo: event.tenantId)
          .get(),
    ]);
    final jobs = results[0].docs.map((d) => {...d.data(), 'id': d.id}).toList();
    // A visit's assignees are on its linked card.
    final assignees = <String, dynamic>{
      for (final job in jobs)
        if (job['origin'] is Map && job['origin']['siteVisitId'] != null)
          '${job['origin']['siteVisitId']}': job['assignedEmployees'],
    };
    // A converted visit is already counted as its job.
    final visits = results[1].docs
        .where(
          (d) =>
              d.data()['scheduledAt'] != null &&
              !const [
                'converted',
                'cancelled',
                'skipped',
              ].contains(d.data()['status']),
        )
        .map(
          (d) => <String, dynamic>{
            'id': d.id,
            'jobReference': 'Site visit',
            'customerName': d.data()['customerName'],
            'scheduledAt': d.data()['scheduledAt'],
            'noTimeRequired': d.data()['noTimeRequired'] == true,
            'assignedEmployees': assignees[d.id],
          },
        );
    return jobsUnderEvent(event, [...jobs, ...visits]);
  }

  /// The job as saved, or null when it cannot be read.
  static Future<Map<String, dynamic>?> storedJob(String jobId) async {
    try {
      return (await _db.collection('jobs').doc(jobId).get()).data();
    } catch (e) {
      debugPrint('Could not read job $jobId: $e');
      return null;
    }
  }

  /// Why [job] cannot take its time, or null when it can. A failed check lets
  /// the save go ahead: the backend guard still applies to jobs.
  static Future<String?> jobBlockReason(
    Map<String, dynamic> job, {
    Map<String, dynamic>? previous,
  }) async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || jobBlockInterval(job) == null) return null;
    try {
      final conflicts = blockingJobConflicts(
        job,
        await fetch(tenantId),
        previous: previous,
      );
      if (conflicts.isEmpty) return null;
      return 'This job overlaps the Private Event "${conflicts.first.title}". '
          'Move the Private Event or choose another time.';
    } catch (e) {
      debugPrint('Private Event check failed: $e');
      return null;
    }
  }

  /// The same check for a site visit, which has no backend guard.
  static Future<String?> siteVisitBlockReason({
    required DateTime scheduledAt,
    required bool noTimeRequired,
    List<dynamic>? assignedEmployees,
    String? tenantId,
  }) async {
    final tenant = tenantId ?? AppPreferences.getTenantId();
    if (tenant == null) return null;
    try {
      final conflicts = jobPrivateEventConflicts({
        'scheduledAt': scheduledAt,
        'noTimeRequired': noTimeRequired,
        'assignedEmployees': assignedEmployees,
      }, await fetch(tenant));
      if (conflicts.isEmpty) return null;
      return 'This site visit overlaps the Private Event '
          '"${conflicts.first.title}". Move the Private Event or choose '
          'another time.';
    } catch (e) {
      debugPrint('Private Event check failed: $e');
      return null;
    }
  }
}
