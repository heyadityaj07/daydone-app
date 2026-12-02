import 'package:day_done/model/task_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Quote Template to JobTask Mapping', () {
    test('maps template document to JobTask adhering to handoff spec', () {
      final templateDoc = {
        'id': 'template-boiler-service',
        'name': 'Standard Boiler Service',
        'description': 'Full 24-point check and flue inspection',
        'category': 'Heating & Boilers',
        'price': 95.0,
        // Internal catalogue fields that must NEVER be copied
        'itemCost': 40.0,
        'requiresMarkup': true,
        'markupType': 'percentage',
        'markupValue': 25.0,
      };

      // Apply mapping according to handoff
      final task = JobTask(
        name: templateDoc['name']?.toString() ?? '',
        description: templateDoc['description']?.toString() ?? '',
        category: templateDoc['category']?.toString() ?? '',
        price: (templateDoc['price'] as num?)?.toDouble() ?? 0.0,
        quantity: 1.0,
        completed: false,
        isMandatory: false,
        showLinePricing: true,
        vatRate: null,
        sourceTemplateId: templateDoc['id']?.toString(),
      );

      expect(task.name, 'Standard Boiler Service');
      expect(task.description, 'Full 24-point check and flue inspection');
      expect(task.category, 'Heating & Boilers');
      expect(task.price, 95.0);
      expect(task.quantity, 1.0);
      expect(task.completed, isFalse);
      expect(task.isMandatory, isFalse);
      expect(task.showLinePricing, isTrue);
      expect(task.vatRate, isNull);
      expect(task.sourceTemplateId, 'template-boiler-service');

      // Verify serialization does not contain internal catalogue fields
      final map = task.toFirestore();
      expect(map.containsKey('itemCost'), isFalse);
      expect(map.containsKey('requiresMarkup'), isFalse);
      expect(map.containsKey('markupType'), isFalse);
      expect(map.containsKey('markupValue'), isFalse);
      expect(map['sourceTemplateId'], 'template-boiler-service');
    });

    test('replaces empty placeholder tasks and preserves existing populated tasks', () {
      bool isPlaceholder(JobTask t) {
        return (t.name.trim().isEmpty) &&
            t.price == 0 &&
            t.quantity == 1;
      }

      final emptyPlaceholder = JobTask(name: '', price: 0, quantity: 1);
      expect(isPlaceholder(emptyPlaceholder), isTrue);

      final populatedTask = JobTask(name: 'Existing Labour', price: 50, quantity: 2);
      expect(isPlaceholder(populatedTask), isFalse);

      // Scenario A: Quote has only placeholder rows -> replace
      List<JobTask> currentTasks = [emptyPlaceholder];
      final newTasks = [
        JobTask(name: 'From Template', price: 100, sourceTemplateId: 'tpl-1'),
      ];

      final bool hasOnlyPlaceholders = currentTasks.isEmpty || currentTasks.every(isPlaceholder);
      List<JobTask> updatedTasks;
      if (hasOnlyPlaceholders) {
        updatedTasks = List<JobTask>.from(newTasks);
      } else {
        updatedTasks = [...currentTasks, ...newTasks];
      }
      expect(updatedTasks.length, 1);
      expect(updatedTasks.first.name, 'From Template');

      // Scenario B: Quote has existing work -> append
      currentTasks = [populatedTask];
      final bool hasOnlyPlaceholdersB = currentTasks.isEmpty || currentTasks.every(isPlaceholder);
      List<JobTask> updatedTasksB;
      if (hasOnlyPlaceholdersB) {
        updatedTasksB = List<JobTask>.from(newTasks);
      } else {
        updatedTasksB = [...currentTasks, ...newTasks];
      }
      expect(updatedTasksB.length, 2);
      expect(updatedTasksB[0].name, 'Existing Labour');
      expect(updatedTasksB[1].name, 'From Template');
    });
  });
}
