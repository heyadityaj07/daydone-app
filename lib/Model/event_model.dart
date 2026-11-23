class Event {
  final int id;
  final String title;
  final String code;
  final String assignee;
  final String date;
  final String time;
  final double amount;
  final String status; // 'Pending', 'Paid', 'In Progress'
  final String amountstatus;

  Event({
    required this.id,
    required this.title,
    required this.code,
    required this.assignee,
    required this.date,
    required this.time,
    required this.amount,
    required this.status,
    required this.amountstatus,
  });
}
