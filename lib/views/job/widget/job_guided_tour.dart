import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_tour_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Wraps any widget and overlays the guided tour when [JobTourController.isActive] is true.
class JobGuidedTourWrapper extends StatelessWidget {
  final Widget child;

  const JobGuidedTourWrapper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<JobTourController>()) {
      Get.put(JobTourController());
    }
    final tourCtrl = Get.find<JobTourController>();

    return Obx(() {
      return Stack(
        children: [
          child,
          if (tourCtrl.isActive.value) _TourOverlay(tourCtrl: tourCtrl),
        ],
      );
    });
  }
}

class _TourOverlay extends StatelessWidget {
  final JobTourController tourCtrl;

  const _TourOverlay({required this.tourCtrl});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;

    return Stack(
      children: [
        // ── Dim layer (semi-transparent backdrop) ──────────────────────────
        GestureDetector(
          onTap: () {}, // absorb taps
          child: Container(
            color: Colors.black.withOpacity(0.6),
          ),
        ),

        // ── Bottom info panel ───────────────────────────────────────────────
        Align(
          alignment: Alignment.bottomCenter,
          child: Obx(() {
            final step = tourCtrl.current;
            final stepIndex = tourCtrl.currentStep.value;
            final total = tourCtrl.totalSteps;
            final isLast = stepIndex == total - 1;
            final isFirst = stepIndex == 0;

            return _InfoPanel(
              step: step,
              stepIndex: stepIndex,
              total: total,
              isFirst: isFirst,
              isLast: isLast,
              tourCtrl: tourCtrl,
              theme: theme,
              isDark: isDark,
            );
          }),
        ),
      ],
    );
  }
}

class _InfoPanel extends StatelessWidget {
  final dynamic step;
  final int stepIndex;
  final int total;
  final bool isFirst;
  final bool isLast;
  final JobTourController tourCtrl;
  final ThemeConfig theme;
  final bool isDark;

  const _InfoPanel({
    required this.step,
    required this.stepIndex,
    required this.total,
    required this.isFirst,
    required this.isLast,
    required this.tourCtrl,
    required this.theme,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        24, 20, 24, MediaQuery.of(context).padding.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: theme.MstrokeColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Step indicator + tab name chip
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Step ${stepIndex + 1} of $total',
                  style: const TextStyle(
                    color: primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Pulsing tab name indicator
              _PulsingTabChip(tabName: step.tabName),
            ],
          ),
          const SizedBox(height: 14),

          // Title
          Text(
            step.title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: theme.titleColor,
            ),
          ),
          const SizedBox(height: 8),

          // Body
          Text(
            step.body,
            style: TextStyle(
              fontSize: 14,
              color: theme.MsecondaryText,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 24),

          // Buttons row
          Row(
            children: [
              // Back / Skip
              if (isFirst)
                TextButton(
                  onPressed: tourCtrl.skip,
                  style: TextButton.styleFrom(
                    foregroundColor: theme.MsecondaryText,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  child: const Text('Skip', style: TextStyle(fontSize: 14)),
                )
              else
                OutlinedButton(
                  onPressed: tourCtrl.back,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: theme.MstrokeColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  child: Text(
                    'Back',
                    style: TextStyle(color: theme.MprimaryText, fontSize: 14),
                  ),
                ),
              const Spacer(),

              // Next / Finish
              ElevatedButton(
                onPressed: isLast
                    ? () {
                        tourCtrl.finish();
                        // Show "You're Ready!" dialog
                        Future.delayed(const Duration(milliseconds: 300), () {
                          Get.dialog(
                            const _YoureReadyDialog(),
                            barrierDismissible: false,
                          );
                        });
                      }
                    : tourCtrl.next,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: Text(
                  isLast ? 'Finish' : 'Next',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Animated chip that pulses when displayed to highlight the current tab.
class _PulsingTabChip extends StatefulWidget {
  final String tabName;

  const _PulsingTabChip({required this.tabName});

  @override
  State<_PulsingTabChip> createState() => _PulsingTabChipState();
}

class _PulsingTabChipState extends State<_PulsingTabChip>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _scale = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
    // Pulse twice then stop
    _ctrl.forward().then((_) => _ctrl.reverse());
  }

  @override
  void didUpdateWidget(covariant _PulsingTabChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tabName != widget.tabName) {
      _ctrl.forward(from: 0).then((_) => _ctrl.reverse());
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: primary,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          widget.tabName,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ─── "🎉 You're Ready!" final dialog ──────────────────────────────────────────

class _YoureReadyDialog extends StatelessWidget {
  const _YoureReadyDialog();

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: theme.McardBackground,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 72, width: 72,
              decoration: BoxDecoration(
                color: primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Center(child: Text('🎉', style: TextStyle(fontSize: 38))),
            ),
            const SizedBox(height: 20),
            Text(
              "You're Ready!",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: theme.titleColor,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              "Your first job has been created and you've seen how the Job Card is organised.\n\nNow complete your job details, build your quote and start managing your work with DayDone.",
              style: TextStyle(fontSize: 15, color: theme.MsecondaryText, height: 1.6),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  Get.back(); // close dialog
                  // Return to Details tab (already done by JobTourController.finish())
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Start Editing Job',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
