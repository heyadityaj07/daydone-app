import 'package:day_done/model/onboarding_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class OnboardingController extends GetxController {
  var currentIndex = 0.obs;

  void changePage(int index) {
    currentIndex.value = index;
  }

  final PageController pageController = PageController();

  final List<OnboardingModel> pages = [
    OnboardingModel(
      image: 'assets/images/Meeting-pana.png',
      title: "Manage Your Entire\nBusiness in One Place",
    ),
    OnboardingModel(
      image: 'assets/images/Progress overview-cuate.png',
      title: "Assign Jobs, Track\nProgress, Stay in Control",
    ),
    OnboardingModel(
      image: 'assets/images/Printing invoices-rafiki.png',
      title: "Send Quotes, Invoices,\nand Updates Instantly",
    ),
  ];

  void nextPage(int totalPages) {
    if (currentIndex.value < totalPages - 1) {
      currentIndex.value++;
    } else {
      // Navigate to Auth Screen
      AppPreferences.setOnBoardingCompleted(true);
      Get.offAllNamed(Routes.signIn);
    }
  }

  nextvalue() {
    if (currentIndex.value < pages.length - 1) {
      pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeIn,
      );
    } else {
      AppPreferences.setOnBoardingCompleted(true);
      Get.offAllNamed(Routes.signIn);
    }
  }

  void skip() {
    AppPreferences.setOnBoardingCompleted(true);
    Get.offAllNamed(Routes.signIn);
  }
}
