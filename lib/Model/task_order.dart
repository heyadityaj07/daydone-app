/// Line items in the order, and with the contents, the web shows them.
/// Port of the web's `src/utils/taskOrder.js`.
library;

bool _isId(dynamic value) => value is String && value.trim().isNotEmpty;

num _numberOr(dynamic value, num fallback) =>
    value is num ? value : num.tryParse('$value') ?? fallback;

bool _sameLine(Map entry, Map task) =>
    (entry['name'] ?? '') == (task['name'] ?? '') &&
    _numberOr(entry['price'], 0) == _numberOr(task['price'], 0) &&
    _numberOr(entry['quantity'], 1) == _numberOr(task['quantity'], 1);

/// Matches the job's `tasks` field (ids, or embedded maps on older jobs) to the
/// documents in the `tasks` collection. Each document is used once, so two
/// lines that read the same stay two lines. Documents the job no longer lists
/// are left out.
List<Map<String, dynamic>> orderTasksByJob(
  dynamic jobTasks,
  List<Map<String, dynamic>> fetched,
) {
  if (jobTasks is! List || jobTasks.isEmpty) return List.of(fetched);

  final unused = List.of(fetched);
  Map<String, dynamic>? take(bool Function(Map<String, dynamic>) matches) {
    final index = unused.indexWhere(matches);
    return index < 0 ? null : unused.removeAt(index);
  }

  final ordered = <Map<String, dynamic>>[];
  final seenIds = <String>{};
  void push(Map<String, dynamic>? task) {
    if (task == null) return;
    final id = task['id'];
    if (_isId(id) && !seenIds.add(id as String)) return;
    ordered.add(task);
  }

  for (final entry in jobTasks) {
    if (_isId(entry)) {
      push(take((task) => task['id'] == entry));
      continue;
    }
    if (entry is! Map) continue;
    final match =
        (_isId(entry['id'])
            ? take((task) => task['id'] == entry['id'])
            : null) ??
        take((task) => _sameLine(entry, task));
    push(match ?? Map<String, dynamic>.from(entry));
  }

  return ordered.isEmpty ? List.of(fetched) : ordered;
}

/// Whether the job lists its line items by id, as the web saves them.
bool listsTaskIds(dynamic jobTasks) =>
    jobTasks is List && jobTasks.isNotEmpty && jobTasks.every(_isId);
