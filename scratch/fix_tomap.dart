import 'dart:io';

void main() {
  var content = File('lib/model/home_job_model.dart').readAsStringSync();
  
  if (!content.contains("'discountType': discountType,")) {
    final oldToMapEnd = '''      'tasks': tasks,
      'employeeTasks': employeeTasks, // ADDED
      'paymentRecords': paymentRecords,
      'allowedPaymentMethods': allowedPaymentMethods,
      'assignedEmployees': assignedEmployees, // ADDED
      'todos': todos, // NEW
      'accountingSync': accountingSync,
      'vatSnapshot': vatSnapshot,
      'automaticReminderCount': automaticReminderCount,
      'endDate': endDate,
      'flexibleDateEnabled': flexibleDateEnabled,
      'flexibleDateEnd': flexibleDateEnd,
      'flexibleDateStart': flexibleDateStart,
      'hasQuote': hasQuote,
      'quoteMode': quoteMode,
    };''';
    
    final newToMapEnd = '''      'tasks': tasks,
      'employeeTasks': employeeTasks, // ADDED
      'paymentRecords': paymentRecords,
      'allowedPaymentMethods': allowedPaymentMethods,
      'assignedEmployees': assignedEmployees, // ADDED
      'todos': todos, // NEW
      'accountingSync': accountingSync,
      'vatSnapshot': vatSnapshot,
      'automaticReminderCount': automaticReminderCount,
      'endDate': endDate,
      'flexibleDateEnabled': flexibleDateEnabled,
      'flexibleDateEnd': flexibleDateEnd,
      'flexibleDateStart': flexibleDateStart,
      'hasQuote': hasQuote,
      'quoteMode': quoteMode,
      'discountType': discountType,
      'discountValue': discountValue,
    };''';
    
    content = content.replaceFirst(oldToMapEnd, newToMapEnd);
    File('lib/model/home_job_model.dart').writeAsStringSync(content);
    print("Fixed toMap");
  } else {
    print("Already fixed");
  }
}
