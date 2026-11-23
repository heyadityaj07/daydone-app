import 'dart:io';

void main() {
  var content = File('lib/controller/owner/job/job_details_controller.dart').readAsStringSync();
  
  if (!content.contains('void clearUnsavedChanges()')) {
    final methodStr = '''
  void clearUnsavedChanges() {
    _unsavedFields.clear();
    _unsavedTasks.clear();
    _hasUnsavedTasks = false;
    hasUnsavedChanges.value = false;
    refreshJobData(); // re-fetch to overwrite any local modified state
  }
''';
    // insert it before saveUnsavedChanges
    content = content.replaceFirst('  Future<bool> saveUnsavedChanges({', methodStr + '\n  Future<bool> saveUnsavedChanges({');
    File('lib/controller/owner/job/job_details_controller.dart').writeAsStringSync(content);
  }
  
  var screenContent = File('lib/views/job/screen/job_details_screen.dart').readAsStringSync();
  if (!screenContent.contains('controller.clearUnsavedChanges()')) {
    final oldAction = '''            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Leave", style: TextStyle(color: Colors.white)),
            ),''';
    final newAction = '''            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
              ),
              onPressed: () {
                controller.clearUnsavedChanges();
                Navigator.pop(context, true);
              },
              child: const Text("Leave", style: TextStyle(color: Colors.white)),
            ),''';
            
    screenContent = screenContent.replaceFirst(oldAction, newAction);
    File('lib/views/job/screen/job_details_screen.dart').writeAsStringSync(screenContent);
  }
}
