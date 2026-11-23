import 'package:day_done/configure/color.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

enum InteractiveTourStep {
  none,
  homeAddJob,
  addJobCustomer,
  createJobBtn,
  quoteTab,
  addLineItem,
  addPrice,
  detailsTab,
  ownerSelection,
  dateSelection,
  jobActions,
  sendQuoteAction,
}

class InteractiveTourController extends GetxController {
  static InteractiveTourController get to =>
      Get.find<InteractiveTourController>();

  final Rx<InteractiveTourStep> currentStep = InteractiveTourStep.none.obs;
  final RxBool isActive = false.obs;

  TutorialCoachMark? tutorialCoachMark;

  // Global Keys for Tutorial Targets
  final GlobalKey homeAddJobKey = GlobalKey();

  // Add Job Screen
  final GlobalKey addJobCustomerKey = GlobalKey();
  final GlobalKey createJobBtnKey = GlobalKey();

  // Job Details Screen
  final GlobalKey quoteTabKey = GlobalKey();
  final GlobalKey detailsTabKey = GlobalKey();
  final GlobalKey addLineItemKey = GlobalKey();
  final GlobalKey addPriceKey = GlobalKey();
  final GlobalKey ownerSelectionKey = GlobalKey();
  final GlobalKey dateSelectionKey = GlobalKey();
  final GlobalKey jobActionsKey = GlobalKey();
  final GlobalKey sendQuoteActionKey = GlobalKey();

  void startTour({BuildContext? context}) {
    isActive.value = true;
    currentStep.value = InteractiveTourStep.homeAddJob;

    if (context != null) {
      showTutorial(
        context: context,
        targets: [
          buildTarget(
            identify: "homeAddJob",
            key: homeAddJobKey,
            title: "Create Your First Job",
            description:
                "Tap here to create a new job and start the interactive tour.",
          ),
        ],
      );
    }
  }

  void endTour() {
    isActive.value = false;
    currentStep.value = InteractiveTourStep.none;
    tutorialCoachMark?.finish();
    tutorialCoachMark = null;
  }

  void advanceTo(InteractiveTourStep nextStep) {
    if (!isActive.value) return;
    tutorialCoachMark?.finish();
    currentStep.value = nextStep;
  }

  void showTutorial({
    required BuildContext context,
    required List<TargetFocus> targets,
    Function(TargetFocus)? onClickTarget,
    Function()? onSkip,
    Function()? onFinish,
  }) {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!context.mounted) return;
      tutorialCoachMark?.finish();
      tutorialCoachMark = TutorialCoachMark(
        targets: targets,
        colorShadow: Colors.black,
        textSkip: "SKIP",
        paddingFocus: 10,
        opacityShadow: 0.8,
        onFinish: () {
          if (onFinish != null) onFinish();
        },
        onClickTarget: (target) {
          if (onClickTarget != null) onClickTarget(target);
        },
        onSkip: () {
          endTour();
          if (onSkip != null) onSkip();
          return true;
        },
      )..show(context: context);
    });
  }

  TargetFocus buildTarget({
    required String identify,
    required GlobalKey key,
    required String title,
    required String description,
    ContentAlign align = ContentAlign.bottom,
    ShapeLightFocus shape = ShapeLightFocus.RRect,
    double radius = 16.0,
    String? buttonText,
    VoidCallback? onNextTap,
  }) {
    return TargetFocus(
      identify: identify,
      keyTarget: key,
      shape: shape,
      radius: radius,
      alignSkip: Alignment.topRight,
      contents: [
        TargetContent(
          align: align,
          builder: (context, controller) {
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
                border: Border.all(
                  color: Colors.white.withOpacity(0.08),
                  width: 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      fontSize: 18.0,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    description,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.75),
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: () {
                        if (onNextTap != null) {
                          onNextTap();
                        } else {
                          controller.next();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorPrimary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        buttonText ?? "Next",
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
