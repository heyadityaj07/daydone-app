import 'package:flutter/material.dart';

/// Single source of truth for payment status colours, mirroring web:
/// pending = amber, partial = orange, paid / customer paid = green,
/// anything else = grey. Legacy `unpaid` is treated as pending.
Color paymentStatusColor(String status) {
  switch (status.trim().toLowerCase()) {
    case 'paid':
    case 'customer_paid':
    case 'verified':
    case 'succeeded':
      return const Color(0xFF16A34A);
    case 'partial':
      return const Color(0xFFEA580C);
    case 'pending':
    case 'unpaid':
    case '':
      return const Color(0xFFD97706);
    default:
      return Colors.grey;
  }
}
