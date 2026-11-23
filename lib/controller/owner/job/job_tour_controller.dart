import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:get/get.dart';

/// Model for a single tour step
class TourStep {
  final String tabName;
  final String title;
  final String body;

  const TourStep({
    required this.tabName,
    required this.title,
    required this.body,
  });
}

class JobTourController extends GetxController {
  final RxBool isActive = false.obs;
  final RxInt currentStep = 0.obs; // 0-based index
  final RxBool isCompleted = false.obs;

  static const List<TourStep> tourSteps = [
    TourStep(
      tabName: 'Details',
      title: 'Details',
      body:
          'Everything about your job starts here.\n\nUse this page to update customer details, change the property address, assign employees, schedule work, update job status and add your service description.',
    ),
    TourStep(
      tabName: 'Quote',
      title: 'Quote',
      body:
          'Build professional quotes using saved items and templates.\n\nAdd options, upgrades and discounts. Once accepted, everything remains linked to the Job Card.',
    ),
    TourStep(
      tabName: 'Payment',
      title: 'Payment',
      body:
          'Once work has been completed, send invoices, record payments and keep track of outstanding balances.',
    ),
    TourStep(
      tabName: 'To-Do',
      title: 'To-Do',
      body:
          'Create task lists for your employees.\n\nEmployees can complete these from the DayDone mobile app while carrying out the work. This replaces using quote line items as tasks.',
    ),
    TourStep(
      tabName: 'Report',
      title: 'Report',
      body:
          'Generate professional reports for completed work.\n\nInclude completed tasks, notes, photos and other job information to provide a record for your customer.',
    ),
    TourStep(
      tabName: 'Photos',
      title: 'Photos',
      body:
          'Capture before, during and after photos directly from site.\n\nKeep a complete visual history of every job.',
    ),
    TourStep(
      tabName: 'Job Notes',
      title: 'Job Notes',
      body:
          'Store internal notes, reminders and important information for your team.\n\nThese are not visible to customers.',
    ),
    TourStep(
      tabName: 'Documents',
      title: 'Documents',
      body:
          'Keep certificates, manuals, drawings, warranties and customer paperwork organised in one place.',
    ),
    TourStep(
      tabName: 'Expenses',
      title: 'Expenses',
      body:
          'Record materials, subcontractor costs and additional expenses.\n\nTrack the profitability of every job from one location.',
    ),
  ];

  int get totalSteps => tourSteps.length;
  TourStep get current => tourSteps[currentStep.value];

  void startTour() {
    currentStep.value = 0;
    isCompleted.value = false;
    isActive.value = true;
    _switchToCurrentTab();
  }

  void next() {
    if (currentStep.value < totalSteps - 1) {
      currentStep.value++;
      _switchToCurrentTab();
    }
  }

  void back() {
    if (currentStep.value > 0) {
      currentStep.value--;
      _switchToCurrentTab();
    }
  }

  void skip() {
    _endTour();
  }

  void finish() {
    isCompleted.value = true;
    _endTour();
  }

  void _endTour() {
    isActive.value = false;
    // Return to Details tab
    if (Get.isRegistered<AddJobController>()) {
      Get.find<AddJobController>().selectedTab.value = 'Details';
    }
  }

  void _switchToCurrentTab() {
    if (Get.isRegistered<AddJobController>()) {
      Get.find<AddJobController>().selectedTab.value =
          tourSteps[currentStep.value].tabName;
    }
  }
}
