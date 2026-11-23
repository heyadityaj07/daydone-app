import 'package:day_done/model/InvoiceModel.dart';

class DebtModel {
  final String customerId;
  final String name;
  final String email;
  final String phone;
  final double totalOwed;
  final String status; // Usually "Overdue", "Due Soon", etc.
  final List<InvoiceModel> invoices;

  DebtModel({
    required this.customerId,
    required this.name,
    this.email = '',
    this.phone = '',
    required this.totalOwed,
    required this.status,
    required this.invoices,
  });

  // Helper to format as string for display if needed
  String get formattedAmount => "£${totalOwed.toStringAsFixed(2)}";
}
