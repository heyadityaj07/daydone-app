class InvoiceModel {
  final String title;
  final String jobId;
  final String amount;
  final double remainingAmount;
  final String dueDate;
  final String dueIn;
  final double credit;
  final DateTime? scheduledAt;

  final DateTime? lastReminderSent;
  final int reminderCount;

  InvoiceModel({
    required this.title,
    required this.jobId,
    required this.amount,
    required this.remainingAmount,
    required this.dueDate,
    required this.dueIn,
    required this.credit,
    this.scheduledAt,
    this.lastReminderSent,
    this.reminderCount = 0,
  });
}
