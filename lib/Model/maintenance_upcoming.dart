/// Reminders still to come, as the web lists them: pending or skipped, with a
/// `yyyy-MM-dd` due date of [today] or later, oldest first.
List<Map<String, dynamic>> upcomingServices(
  List<Map<String, dynamic>> reminders,
  String today,
) {
  return reminders.where((reminder) {
    final status = reminder['lifecycleStatus'];
    final due = reminder['dueDate'];
    return (status == 'pending' || status == 'skipped') &&
        due is String &&
        due.compareTo(today) >= 0;
  }).toList()..sort(
    (a, b) => (a['dueDate'] as String).compareTo(b['dueDate'] as String),
  );
}
