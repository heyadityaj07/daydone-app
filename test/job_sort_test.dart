import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/model/job_sort.dart';
import 'package:flutter_test/flutter_test.dart';

HomeJobModel job(String reference, [String title = '']) =>
    HomeJobModel.fromMap({'jobReference': reference, 'title': title}, 'id');

List<String> sorted(List<HomeJobModel> jobs) =>
    (jobs..sort(compareJobsAlphabetically)).map(jobSortLabel).toList();

void main() {
  test('orders numbers numerically, not as text', () {
    expect(
      sorted([job('PSS-40'), job('PSS-8'), job('PSS-10'), job('PSS-9')]),
      ['PSS-8', 'PSS-9', 'PSS-10', 'PSS-40'],
    );
  });

  test('ignores case and leading zeros', () {
    expect(
      sorted([job('QRS-1'), job('pss-2'), job('ABC-1'), job('PSS-40')]),
      ['ABC-1', 'pss-2', 'PSS-40', 'QRS-1'],
    );
    expect(compareJobsAlphabetically(job('PSS-8'), job('pss-08')), 0);
  });

  test('uses the title without a reference and puts blanks last', () {
    expect(
      sorted([job('', ''), job('', 'Boiler'), job('ABC-1', 'Zebra')]),
      ['ABC-1', 'Boiler', ''],
    );
  });
}
