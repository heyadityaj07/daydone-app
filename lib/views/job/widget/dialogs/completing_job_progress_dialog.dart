import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CompletingJobProgressDialog extends StatelessWidget {
  final RxInt currentStep;
  final RxBool isComplete;
  final VoidCallback? onDismiss;

  const CompletingJobProgressDialog({
    super.key,
    required this.currentStep,
    required this.isComplete,
    this.onDismiss,
  });

  static BuildContext? _dialogContext;
  static bool _isOpen = false;
  static bool get isOpen => _isOpen;

  static void show({
    required RxInt currentStep,
    required RxBool isComplete,
    VoidCallback? onDismiss,
  }) {
    if (_isOpen) return;
    _isOpen = true;

    Get.dialog(
      CompletingJobProgressDialog(
        currentStep: currentStep,
        isComplete: isComplete,
        onDismiss: () {
          hide();
          onDismiss?.call();
        },
      ),
      barrierDismissible: false,
    ).then((_) {
      _isOpen = false;
      _dialogContext = null;
    });
  }

  static void hide() {
    _isOpen = false;

    // Pop directly via dialog context if mounted
    if (_dialogContext != null && _dialogContext!.mounted) {
      try {
        Navigator.of(_dialogContext!, rootNavigator: true).pop();
      } catch (e) {
        debugPrint(
          "[CompletingJobProgressDialog] error popping via dialogContext: $e",
        );
      }
      _dialogContext = null;
    }

    // Fallback via root navigator or GetX
    try {
      if (Get.isDialogOpen == true) {
        final navState =
            Get.key.currentState ??
            (Get.context != null
                ? Navigator.of(Get.context!, rootNavigator: true)
                : null);
        if (navState != null && navState.canPop()) {
          navState.pop();
        }
      }
    } catch (_) {}
  }

  static const List<String> taskTitles = [
    'Marking job as complete',
    'Saving job information',
    'Creating invoice',
    'Sending invoice to customer',
    'Updating payment status',
  ];

  @override
  Widget build(BuildContext context) {
    _dialogContext = context;
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;

    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: isDark
              ? BorderSide(color: theme.MstrokeColor, width: 1)
              : BorderSide.none,
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Obx(() {
              final done = isComplete.value;
              final step = currentStep.value;

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Top Header Icon ─────────────────────────
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: done
                        ? Container(
                            key: const ValueKey('done_icon'),
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              color: Color(0xFF22C55E),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              size: 38,
                              color: Colors.white,
                            ),
                          )
                        : Container(
                            key: const ValueKey('progress_icon'),
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1E3A8A).withValues(alpha: 0.3)
                                  : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF1D4ED8).withValues(alpha: 0.5)
                                    : const Color(0xFFBFDBFE),
                                width: 1.5,
                              ),
                            ),
                            child: const Icon(
                              Icons.assignment_turned_in_outlined,
                              size: 34,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                  ),
                  const SizedBox(height: 18),

                  // ── Title ────────────────────────────────────
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      done ? 'Job Complete!' : 'Completing Job...',
                      key: ValueKey(done ? 'title_done' : 'title_progress'),
                      textAlign: TextAlign.center,
                      style: outfitBold(
                        fontSize: 20,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),

                  // ── Subtitle ─────────────────────────────────
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      done
                          ? 'Everything has been successfully updated.'
                          : 'Please wait while we finish everything up.',
                      key: ValueKey(done ? 'sub_done' : 'sub_progress'),
                      textAlign: TextAlign.center,
                      style: outfitRegular(
                        fontSize: 13,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── 5 Tasks List ─────────────────────────────
                  ...List.generate(taskTitles.length, (index) {
                    final isTaskDone = done || step > index;
                    final isTaskCurrent = !done && step == index;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Row(
                        children: [
                          // Status indicator icon
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: Center(
                              child: isTaskDone
                                  ? Container(
                                      width: 20,
                                      height: 20,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF22C55E),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.check_rounded,
                                        size: 13,
                                        color: Colors.white,
                                      ),
                                    )
                                  : isTaskCurrent
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                              Color(0xFF2563EB),
                                            ),
                                          ),
                                        )
                                      : Container(
                                          width: 18,
                                          height: 18,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: isDark
                                                  ? const Color(0xFF4B5563)
                                                  : const Color(0xFFD1D5DB),
                                              width: 1.8,
                                            ),
                                          ),
                                        ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Task Title
                          Expanded(
                            child: Text(
                              taskTitles[index],
                              style: outfitMedium(
                                fontSize: 13.5,
                                color: isTaskDone
                                    ? theme.MprimaryText
                                    : isTaskCurrent
                                        ? (isDark
                                            ? Colors.white
                                            : const Color(0xFF111827))
                                        : theme.MsecondaryText
                                            .withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 10),

                  // ── Bottom Section (Notice vs Complete Button) ─
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    child: done
                        ? SizedBox(
                            key: const ValueKey('done_button'),
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () {
                                hide();
                                onDismiss?.call();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2563EB),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 11),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: const [
                                      Icon(
                                        Icons.check_rounded,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Complete!',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Returning to job...',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color:
                                          Colors.white.withValues(alpha: 0.85),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : Container(
                            key: const ValueKey('notice_pill'),
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1E293B)
                                  : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF334155)
                                    : const Color(0xFFDBEAFE),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 18,
                                  color: isDark
                                      ? const Color(0xFF60A5FA)
                                      : const Color(0xFF2563EB),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    "Please don't close the app while this is in progress.",
                                    style: outfitRegular(
                                      fontSize: 12,
                                      color: isDark
                                          ? const Color(0xFF93C5FD)
                                          : const Color(0xFF1E40AF),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}
