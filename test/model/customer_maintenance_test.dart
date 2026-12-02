import 'package:day_done/model/customer_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Customer Maintenance Reminder Badge Logic', () {
    test('Customer model defaults hasActiveMaintenanceReminder to false', () {
      final customer = Customer(
        id: 'cust-1',
        name: 'John Doe',
        email: 'john@example.com',
        phone: '07123456789',
        jobType: 'Residential',
        activeJobs: 1,
        status: 'Active',
      );
      expect(customer.hasActiveMaintenanceReminder, isFalse);
    });

    test('Customer.copyWith updates hasActiveMaintenanceReminder', () {
      final customer = Customer(
        id: 'cust-1',
        name: 'John Doe',
        email: 'john@example.com',
        phone: '07123456789',
        jobType: 'Residential',
        activeJobs: 1,
        status: 'Active',
        hasActiveMaintenanceReminder: false,
      );

      final updated = customer.copyWith(hasActiveMaintenanceReminder: true);
      expect(updated.hasActiveMaintenanceReminder, isTrue);
      expect(updated.id, 'cust-1');
      expect(updated.name, 'John Doe');
      expect(updated.email, 'john@example.com');
    });

    test('Customer handles hasActiveMaintenanceReminder correctly', () {
      final customerWithBadge = Customer(
        id: 'cust-2',
        name: 'Alice Smith',
        email: 'alice@example.com',
        phone: '07987654321',
        jobType: 'Commercial',
        activeJobs: 2,
        status: 'Active',
        hasActiveMaintenanceReminder: true,
      );
      expect(customerWithBadge.hasActiveMaintenanceReminder, isTrue);

      final customerWithoutBadge = Customer(
        id: 'cust-3',
        name: 'Bob Jones',
        email: 'bob@example.com',
        phone: '07111222333',
        jobType: 'Residential',
        activeJobs: 0,
        status: 'Active',
        hasActiveMaintenanceReminder: false,
      );
      expect(customerWithoutBadge.hasActiveMaintenanceReminder, isFalse);
    });

    test('Filters maintenanceConfigurations matching the web handoff rule', () {
      // Handoff rule:
      // enabled == true -> show badge (customer ID in active set)
      // enabled == false (paused) -> no badge
      // deleted programmes -> doc removed -> no badge
      final rawDocs = [
        {
          'tenantId': 'tenant-1',
          'customerId': 'cust-active-1',
          'enabled': true,
          'reminderName': 'Annual Boiler Service',
        },
        {
          'tenantId': 'tenant-1',
          'customerId': 'cust-paused-1',
          'enabled': false, // paused programme
          'reminderName': 'Quarterly Filter Check',
        },
        {
          'tenantId': 'tenant-1',
          'customerId': 'cust-active-2',
          'enabled': true,
          'reminderName': 'Safety Inspection',
        },
        {
          'tenantId': 'tenant-1',
          'customerId': '', // invalid ID
          'enabled': true,
        },
      ];

      final Set<String> activeIds = rawDocs
          .where((d) => d['enabled'] == true)
          .map((d) => d['customerId']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet();

      expect(activeIds.contains('cust-active-1'), isTrue);
      expect(activeIds.contains('cust-active-2'), isTrue);
      expect(activeIds.contains('cust-paused-1'), isFalse);
      expect(activeIds.length, 2);
    });
  });
}
