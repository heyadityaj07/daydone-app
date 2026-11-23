import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controller/owner/auth_controller/onboardingcontroller.dart';

class OnboardingScreen extends GetView<OnboardingController> {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Initialize Theme configuration
    final theme = ThemeConfig(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(
              theme.isDarkMode
                  ? "assets/images/darkmode/darkmodesplash.png"
                  : "assets/images/Frame.png",
            ),
            fit: BoxFit.cover,
          ),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: theme.isDarkMode
                ? [Colors.transparent, black.withOpacity(1.0)]
                : [Colors.transparent, white.withOpacity(1.0)],
            stops: const [0.2, 0.9],
          ),
        ),
        child: Obx(
          () => Stack(
            children: [
              PageView.builder(
                controller: controller.pageController,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: controller.pages.length,
                onPageChanged: controller.changePage,
                itemBuilder: (context, index) {
                  final data = controller.pages[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 80),
                        // Illustration
                        Expanded(
                          flex: 4,
                          child: Center(
                            child: Image.asset(data.image, fit: BoxFit.contain),
                          ),
                        ),
                        const SizedBox(height: 40),
                        // Title
                        Expanded(
                          flex: 2,
                          child: Text(
                            data.title,
                            textAlign: TextAlign.center,
                            style: outfitBold(
                              fontSize: 28,
                              color: theme.titleColor,
                            ),
                          ),
                        ),
                        const SizedBox(
                          height: 160,
                        ), // Room for bottom components
                      ],
                    ),
                  );
                },
              ),

              // Skip Button
              Positioned(
                top: 50,
                right: 24,
                child: GestureDetector(
                  onTap: controller.skip,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: theme.isDarkMode
                            ? white.withOpacity(0.3)
                            : white.withOpacity(0.5),
                        width: 1.5,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      "Skip",
                      style: outfitMedium(fontSize: 14, color: white),
                    ),
                  ),
                ),
              ),

              // Footer Controls
              Positioned(
                bottom: 30,
                left: 24,
                right: 24,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Indicators
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        controller.pages.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: controller.currentIndex.value == index
                              ? 24
                              : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: controller.currentIndex.value == index
                                ? theme.activeColor
                                : theme.indicatorInactiveColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Main Action Button
                    GestureDetector(
                      onTap: () => controller.nextvalue(),
                      child: Container(
                        width: double.infinity,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [gradientStart, gradientEnd],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: primary.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            controller.currentIndex.value ==
                                    controller.pages.length - 1
                                ? "Get Started"
                                : "Next",
                            style: outfitBold(fontSize: 16, color: white),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Terms and Privacy
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Terms of use",
                          style: outfitRegular(
                            fontSize: 12,
                            color: theme.footerLinkColor,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            "|",
                            style: outfitRegular(
                              fontSize: 12,
                              color: theme.footerLinkColor,
                            ),
                          ),
                        ),
                        Text(
                          "Privacy Policy",
                          style: outfitRegular(
                            fontSize: 12,
                            color: theme.footerLinkColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
