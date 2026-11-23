class Holiday {
  final int id;
  final String employeeName;
  final String employeeEmail;
  final String startDate;
  final String endDate;
  final String duration;
  final String note;
  String status; // 'Pending', 'Approved', 'Rejected'

  Holiday({
    required this.id,
    required this.employeeName,
    required this.employeeEmail,
    required this.startDate,
    required this.endDate,
    required this.duration,
    required this.note,
    this.status = 'Pending',
  });
}
