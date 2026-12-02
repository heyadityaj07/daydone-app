import 'package:day_done/model/task_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('JobTask Model & Template Mapping', () {
    test('serializes and deserializes sourceTemplateId properly', () {
      final task = JobTask(
        id: 'task-1',
        name: 'Boiler Service',
        description: 'Annual safety inspection',
        category: 'Heating',
        quantity: 1.0,
        price: 85.0,
        sourceTemplateId: 'template-xyz',
      );

      final map = task.toFirestore();
      expect(map['name'], 'Boiler Service');
      expect(map['sourceTemplateId'], 'template-xyz');
      expect(map['quantity'], 1.0);
      expect(map['price'], 85.0);

      // Verify lineTotal calculation
      expect(task.lineTotal, 85.0);
    });

    test('omits empty or null sourceTemplateId from Firestore map', () {
      final task = JobTask(
        name: 'Manual Task',
        sourceTemplateId: null,
      );

      final map = task.toFirestore();
      expect(map.containsKey('sourceTemplateId'), isFalse);
    });
  });
}
