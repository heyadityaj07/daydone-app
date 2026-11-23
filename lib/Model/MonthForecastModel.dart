import 'package:day_done/model/job_model.dart';

class MonthForecastModel {
  final String month;
  final double revenue;
  final bool isCurrent;
  final List<JobModel> jobs;

  MonthForecastModel({
    required this.month,
    required this.revenue,
    required this.isCurrent,
    required this.jobs,
  });
}
