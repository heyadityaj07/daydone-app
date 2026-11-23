import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/interactive_tour_controller.dart';
import 'package:day_done/controller/owner/job/first_job_modal_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// A drop-in overlay that wraps your page and shows the first-job onboarding
/// modal whenever [FirstJobModalController.isVisible] is true.
///
/// Usage: wrap your HomeScreen with this widget:
///
///   FirstJobModalOverlay(child: HomeScreen())
///
class FirstJobModalOverlay extends StatelessWidget {
  final Widget child;

  const FirstJobModalOverlay({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<FirstJobModalController>();
    return Obx(() {
      return Stack(
        children: [child, if (ctrl.isVisible.value) const _ModalBackdrop()],
      );
    });
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Backdrop + modal router
// ─────────────────────────────────────────────────────────────────────────────

class _ModalBackdrop extends StatelessWidget {
  const _ModalBackdrop();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // Tapping the backdrop does nothing (forces explicit skip / close)
      onTap: () {},
      child: Container(
        color: Colors.black.withOpacity(0.45),
        child: const Center(child: _ModalRouter()),
      ),
    );
  }
}

class _ModalRouter extends StatelessWidget {
  const _ModalRouter();

  @override
  Widget build(BuildContext context) {
    Get.find<FirstJobModalController>();
    return const _WelcomeCard(key: ValueKey('welcome'));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 1 – Welcome card
// ─────────────────────────────────────────────────────────────────────────────

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<FirstJobModalController>();
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Container(
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.5 : 0.12),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Wave emoji badge
              Container(
                height: 72,
                width: 72,
                decoration: BoxDecoration(
                  color: colorPrimary.withOpacity(isDark ? 0.2 : 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text('👋', style: TextStyle(fontSize: 36)),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Welcome to DayDone!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: theme.titleColor,
                  letterSpacing: -0.3,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                "Let's get your business up and running by creating your first job.\n\nIt only takes a minute, and you can add everything else afterwards.",
                style: TextStyle(
                  fontSize: 14,
                  color: theme.MsecondaryText,
                  height: 1.6,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // Get Started button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    if (Get.isRegistered<InteractiveTourController>()) {
                      InteractiveTourController.to.startTour();
                      InteractiveTourController.to.advanceTo(
                        InteractiveTourStep.createJobBtn,
                      );
                    }
                    ctrl.goToForm();
                  },
                  style:
                      ElevatedButton.styleFrom(
                        backgroundColor: colorPrimary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shadowColor: colorPrimary.withOpacity(0.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ).copyWith(
                        overlayColor: WidgetStateProperty.all(
                          Colors.white.withOpacity(0.1),
                        ),
                      ),
                  child: const Text(
                    'Get Started',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Skip button
              Obx(
                () => TextButton(
                  onPressed:
                      ctrl.isSkipping.value
                          ? null
                          : () {
                            if (Get.isRegistered<InteractiveTourController>()) {
                              InteractiveTourController.to.endTour();
                            }
                            ctrl.skipOnboarding();
                          },
                  style: TextButton.styleFrom(
                    foregroundColor: theme.MsecondaryText,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                  child: Text(
                    ctrl.isSkipping.value ? 'Skipping...' : 'Skip',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 2 – Example Job Form
// ─────────────────────────────────────────────────────────────────────────────

class _JobFormCard extends StatelessWidget {
  const _JobFormCard({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<FirstJobModalController>();
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      // child:
      //  Container(
      //   decoration: BoxDecoration(
      //     color: theme.McardBackground,
      //     borderRadius: BorderRadius.circular(24),
      //     boxShadow: [
      //       BoxShadow(
      //         color: Colors.black.withOpacity(isDark ? 0.5 : 0.12),
      //         blurRadius: 32,
      //         offset: const Offset(0, 12),
      //       ),
      //     ],
      //   ),
      //   child: SingleChildScrollView(
      //     padding: const EdgeInsets.all(24),
      //     child: Column(
      //       crossAxisAlignment: CrossAxisAlignment.start,
      //       mainAxisSize: MainAxisSize.min,
      //       children: [
      //         // Header
      //         Row(
      //           mainAxisAlignment: MainAxisAlignment.spaceBetween,
      //           children: [
      //             Text(
      //               'Add Example Job',
      //               style: TextStyle(
      //                 fontSize: 20,
      //                 fontWeight: FontWeight.w800,
      //                 color: theme.titleColor,
      //               ),
      //             ),
      //             GestureDetector(
      //               onTap: ctrl.close,
      //               child: Container(
      //                 padding: const EdgeInsets.all(6),
      //                 decoration: BoxDecoration(
      //                   color: theme.MsecondaryBackground,
      //                   shape: BoxShape.circle,
      //                 ),
      //                 child: Icon(
      //                   Icons.close_rounded,
      //                   size: 18,
      //                   color: theme.MsecondaryText,
      //                 ),
      //               ),
      //             ),
      //           ],
      //         ),
      //         const SizedBox(height: 20),

      //         // Customer (read-only)
      //         _FieldLabel('Customer', theme),
      //         _ReadOnlyField(FirstJobModalController.kCustomerName, theme),
      //         const SizedBox(height: 14),

      //         // Reference + Item
      //         Row(
      //           children: [
      //             Expanded(
      //               child: Column(
      //                 crossAxisAlignment: CrossAxisAlignment.start,
      //                 children: [
      //                   _FieldLabel('Reference', theme),
      //                   _ReadOnlyField(
      //                     FirstJobModalController.kReference,
      //                     theme,
      //                   ),
      //                 ],
      //               ),
      //             ),
      //             const SizedBox(width: 12),
      //             Expanded(
      //               child: Column(
      //                 crossAxisAlignment: CrossAxisAlignment.start,
      //                 children: [
      //                   _FieldLabel('Item', theme),
      //                   _ReadOnlyField(
      //                     FirstJobModalController.kJobTitle,
      //                     theme,
      //                   ),
      //                 ],
      //               ),
      //             ),
      //           ],
      //         ),
      //         const SizedBox(height: 14),

      //         // Price + Quantity
      //         Row(
      //           children: [
      //             Expanded(
      //               child: Column(
      //                 crossAxisAlignment: CrossAxisAlignment.start,
      //                 children: [
      //                   _FieldLabel('Price (£)', theme),
      //                   _ReadOnlyField(FirstJobModalController.kAmount, theme),
      //                 ],
      //               ),
      //             ),
      //             const SizedBox(width: 12),
      //             Expanded(
      //               child: Column(
      //                 crossAxisAlignment: CrossAxisAlignment.start,
      //                 children: [
      //                   _FieldLabel('Quantity', theme),
      //                   _ReadOnlyField(
      //                     FirstJobModalController.kQuantity,
      //                     theme,
      //                   ),
      //                 ],
      //               ),
      //             ),
      //           ],
      //         ),
      //         const SizedBox(height: 14),

      //         // Date + Time
      //         Row(
      //           children: [
      //             Expanded(
      //               child: Column(
      //                 crossAxisAlignment: CrossAxisAlignment.start,
      //                 children: [
      //                   _FieldLabel('Date', theme),
      //                   Obx(
      //                     () => _ReadOnlyField(ctrl.scheduledDate.value, theme),
      //                   ),
      //                 ],
      //               ),
      //             ),
      //             const SizedBox(width: 12),
      //             Expanded(
      //               child: Column(
      //                 crossAxisAlignment: CrossAxisAlignment.start,
      //                 children: [
      //                   _FieldLabel('Time', theme),
      //                   Obx(
      //                     () => _ReadOnlyField(ctrl.scheduledTime.value, theme),
      //                   ),
      //                 ],
      //               ),
      //             ),
      //           ],
      //         ),
      //         const SizedBox(height: 24),

      //         // Next button
      //         Obx(
      //           () => SizedBox(
      //             width: double.infinity,
      //             height: 52,
      //             child: ElevatedButton(
      //               onPressed: ctrl.exampleCustomerId.value == null
      //                   ? null
      //                   : ctrl.goToQuoteStep,
      //               style: ElevatedButton.styleFrom(
      //                 backgroundColor: colorPrimary,
      //                 foregroundColor: Colors.white,
      //                 disabledBackgroundColor: colorPrimary.withOpacity(0.4),
      //                 elevation: 0,
      //                 shape: RoundedRectangleBorder(
      //                   borderRadius: BorderRadius.circular(14),
      //                 ),
      //               ),
      //               child: ctrl.exampleCustomerId.value == null
      //                   ? const SizedBox(
      //                       width: 20,
      //                       height: 20,
      //                       child: CircularProgressIndicator(
      //                         strokeWidth: 2,
      //                         color: Colors.white,
      //                       ),
      //                     )
      //                   : const Text(
      //                       'Next',
      //                       style: TextStyle(
      //                         fontSize: 15,
      //                         fontWeight: FontWeight.w700,
      //                       ),
      //                     ),
      //             ),
      //           ),
      //         ),
      //         const SizedBox(height: 12),

      //         // Back to welcome
      //         Center(
      //           child: TextButton(
      //             onPressed: ctrl.backToWelcome,
      //             style: TextButton.styleFrom(
      //               foregroundColor: theme.MsecondaryText,
      //             ),
      //             child: const Text('Back', style: TextStyle(fontSize: 13)),
      //           ),
      //         ),
      //       ],
      //     ),
      //   ),
      // ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 3 – Send Quotation?
// ─────────────────────────────────────────────────────────────────────────────

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<FirstJobModalController>();
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Container(
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.5 : 0.12),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Send Quotation?',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: theme.titleColor,
                    ),
                  ),
                  GestureDetector(
                    onTap: ctrl.close,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: theme.MsecondaryBackground,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Toggle row
              // Obx(
              //   () => GestureDetector(
              //     onTap: () => ctrl.toggleSendQuote(!ctrl.sendQuote.value),
              //     child: Row(
              //       crossAxisAlignment: CrossAxisAlignment.start,
              //       children: [
              //         _AnimatedCheckbox(
              //           value: ctrl.sendQuote.value,
              //           onChanged: ctrl.toggleSendQuote,
              //         ),
              //         const SizedBox(width: 14),
              //         Expanded(
              //           child: Column(
              //             crossAxisAlignment: CrossAxisAlignment.start,
              //             children: [
              //               Text(
              //                 'Send example quotation',
              //                 style: TextStyle(
              //                   fontSize: 14,
              //                   fontWeight: FontWeight.w700,
              //                   color: theme.titleColor,
              //                 ),
              //               ),
              //               const SizedBox(height: 4),
              //               Text(
              //                 "Turn this on if you'd like to see how the quote email looks. "
              //                 'It will be sent to the email address you registered with.',
              //                 style: TextStyle(
              //                   fontSize: 12,
              //                   color: theme.MsecondaryText,
              //                   height: 1.5,
              //                 ),
              //               ),
              //             ],
              //           ),
              //         ),
              //       ],
              //     ),
              //   ),
              // ),
              const SizedBox(height: 32),

              // // Finish button
              // Obx(
              //   () => SizedBox(
              //     width: double.infinity,
              //     height: 52,
              //     child: ElevatedButton(
              //       onPressed: ctrl.isLoading.value
              //           ? null
              //           : ctrl.finishOnboarding,
              //       style: ElevatedButton.styleFrom(
              //         backgroundColor: colorPrimary,
              //         foregroundColor: Colors.white,
              //         disabledBackgroundColor: colorPrimary.withOpacity(0.5),
              //         elevation: 0,
              //         shape: RoundedRectangleBorder(
              //           borderRadius: BorderRadius.circular(14),
              //         ),
              //       ),
              //       child: ctrl.isLoading.value
              //           ? const SizedBox(
              //               width: 20,
              //               height: 20,
              //               child: CircularProgressIndicator(
              //                 strokeWidth: 2,
              //                 color: Colors.white,
              //               ),
              //             )
              //           : const Text(
              //               'Finish',
              //               style: TextStyle(
              //                 fontSize: 15,
              //                 fontWeight: FontWeight.w700,
              //               ),
              //             ),
              //     ),
              //   ),
              // ),
              const SizedBox(height: 12),

              // Back to form
              // Center(
              //   child: TextButton(
              //     onPressed: ctrl.backToForm,
              //     style: TextButton.styleFrom(
              //       foregroundColor: theme.MsecondaryText,
              //     ),
              //     child: const Text('Back', style: TextStyle(fontSize: 13)),
              //   ),
              // ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared helpers
// ─────────────────────────────────────────────────────────────────────────────

class _FieldLabel extends StatelessWidget {
  final String text;
  final ThemeConfig theme;
  const _FieldLabel(this.text, this.theme);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: theme.labelColor,
        ),
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  final String value;
  final ThemeConfig theme;
  const _ReadOnlyField(this.value, this.theme);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: theme.MsecondaryBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Text(
        value,
        style: TextStyle(
          fontSize: 13,
          color: theme.MsecondaryText,
          fontWeight: FontWeight.w500,
        ),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Small animated square checkbox matching the design system's blue accent.
class _AnimatedCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const _AnimatedCheckbox({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: value ? colorPrimary : Colors.transparent,
          border: Border.all(
            color: value ? colorPrimary : Colors.grey.shade400,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(6),
        ),
        child: value
            ? const Icon(Icons.check_rounded, color: Colors.white, size: 14)
            : null,
      ),
    );
  }
}
