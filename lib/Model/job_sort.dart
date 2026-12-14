import 'package:day_done/model/home_job_model.dart';

/// The headline on the job card: the reference, falling back to the title.
String jobSortLabel(HomeJobModel job) {
  final reference = job.jobReference.trim();
  return reference.isNotEmpty ? reference : job.title.trim();
}

final _chunks = RegExp(r'\d+|\D+');
final _leadingZeros = RegExp(r'^0+(?=\d)');

/// A–Z order matching the web Jobs page: case-insensitive, numbers compare as
/// numbers (PSS-8 before PSS-40), blank labels last.
int compareJobsAlphabetically(HomeJobModel a, HomeJobModel b) {
  final labelA = jobSortLabel(a).toLowerCase();
  final labelB = jobSortLabel(b).toLowerCase();
  if (labelA.isEmpty || labelB.isEmpty) {
    if (labelA == labelB) return 0;
    return labelA.isEmpty ? 1 : -1;
  }

  final partsA = _chunks.allMatches(labelA).map((m) => m[0]!).toList();
  final partsB = _chunks.allMatches(labelB).map((m) => m[0]!).toList();
  for (var i = 0; i < partsA.length && i < partsB.length; i++) {
    var x = partsA[i];
    var y = partsB[i];
    final numeric = _isDigit(x) && _isDigit(y);
    if (numeric) {
      x = x.replaceFirst(_leadingZeros, '');
      y = y.replaceFirst(_leadingZeros, '');
      // A longer number is a bigger number.
      if (x.length != y.length) return x.length.compareTo(y.length);
    }
    final result = x.compareTo(y);
    if (result != 0) return result;
  }
  return partsA.length.compareTo(partsB.length);
}

bool _isDigit(String chunk) {
  final code = chunk.codeUnitAt(0);
  return code >= 48 && code <= 57;
}
