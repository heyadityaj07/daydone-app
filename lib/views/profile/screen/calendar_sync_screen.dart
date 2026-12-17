import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/calendar_sync_controller.dart';
import 'package:day_done/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Link the DayDone calendar to the phone's calendar. View only.
class CalendarSyncScreen extends GetView<CalendarSyncController> {
  const CalendarSyncScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: Get.back,
                    icon: Icon(Icons.arrow_back_ios_new_rounded,
                        size: 20, color: theme.MprimaryText),
                  ),
                  Text(
                    'Calendar Sync',
                    style: outfitBold(fontSize: 20, color: theme.MprimaryText),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 16),
                          Text(
                            'Checking your calendar link…',
                            textAlign: TextAlign.center,
                            style: outfitMedium(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: revealAll([
                      _intro(theme),
                      const SizedBox(height: 20),
                      if (controller.feedUrl.value == null)
                        _createCard(theme)
                      else
                        _linkCard(context, theme),
                      const SizedBox(height: 20),
                      _howTo(theme),
                      const SizedBox(height: 24),
                    ]),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(ThemeConfig theme, {required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: theme.McardBackground,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: theme.MstrokeColor),
      boxShadow: [
        if (!theme.isDarkMode)
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
      ],
    ),
    child: child,
  );

  Widget _intro(ThemeConfig theme) => _card(
    theme,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: primary.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.event_available_rounded, color: primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('See your jobs in your phone calendar',
                  style: outfitBold(fontSize: 16, color: theme.MprimaryText)),
              const SizedBox(height: 6),
              Text(
                'Your jobs and site visits show up in the calendar app you '
                'already use. It is view only: to change a job, open DayDone. '
                'It refreshes every few hours.',
                style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _createCard(ThemeConfig theme) => _card(
    theme,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Create your private link',
            style: outfitBold(fontSize: 15, color: theme.MprimaryText)),
        const SizedBox(height: 6),
        Text(
          'The link is private to you. Anyone who has it can see your jobs, '
          'so do not share it. You can turn it off any time.',
          style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
        ),
        const SizedBox(height: 16),
        _primaryButton(
          label: 'Create calendar link',
          busy: controller.isBusy.value,
          onTap: controller.createLink,
        ),
      ],
    ),
  );

  Widget _linkCard(BuildContext context, ThemeConfig theme) {
    final url = controller.feedUrl.value!;
    final shown = url.length > 54 ? '${url.substring(0, 36)}…${url.substring(url.length - 12)}' : url;
    return _card(
      theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your calendar link',
              style: outfitBold(fontSize: 15, color: theme.MprimaryText)),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.MsecondaryBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              shown,
              style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
            ),
          ),
          const SizedBox(height: 14),
          if (controller.supportsOneTapSubscribe) ...[
            _primaryButton(
              label: 'Add to Calendar',
              busy: controller.isBusy.value,
              onTap: controller.subscribeOnThisPhone,
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: _outlineButton(
                  theme,
                  icon: Icons.copy_rounded,
                  label: 'Copy link',
                  onTap: controller.copyLink,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _outlineButton(
                  theme,
                  icon: Icons.ios_share_rounded,
                  label: 'Share',
                  onTap: controller.shareLink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Divider(height: 1, color: theme.MstrokeColor),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: controller.isBusy.value
                      ? null
                      : () => _confirm(
                            context,
                            title: 'Create a new link?',
                            message:
                                'Your current link will stop working. You will '
                                'need to add the new one to your calendar app.',
                            action: 'Create new link',
                            onConfirm: controller.resetLink,
                          ),
                  child: const Text('Create new link'),
                ),
              ),
              Expanded(
                child: TextButton(
                  onPressed: controller.isBusy.value
                      ? null
                      : () => _confirm(
                            context,
                            title: 'Turn off calendar sync?',
                            message:
                                'Your phone calendar will stop updating. You '
                                'can create a link again later.',
                            action: 'Turn off',
                            onConfirm: controller.turnOff,
                          ),
                  style: TextButton.styleFrom(foregroundColor: errorColor),
                  child: const Text('Turn off'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _howTo(ThemeConfig theme) {
    Widget step(String n, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: primary.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Text(n,
                style: outfitMedium(fontSize: 12, color: primary)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: outfitRegular(fontSize: 13, color: theme.MsecondaryText)),
          ),
        ],
      ),
    );

    return _card(
      theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('How to add it',
              style: outfitBold(fontSize: 15, color: theme.MprimaryText)),
          const SizedBox(height: 12),
          Text('iPhone',
              style: outfitMedium(fontSize: 13, color: theme.MprimaryText)),
          const SizedBox(height: 6),
          step('1', 'Tap Add to Calendar, then Subscribe.'),
          const SizedBox(height: 6),
          Text('Android (Google Calendar)',
              style: outfitMedium(fontSize: 13, color: theme.MprimaryText)),
          const SizedBox(height: 6),
          step('1', 'Tap Copy link.'),
          step('2', 'On a computer, open calendar.google.com. Next to Other calendars, choose + then From URL.'),
          step('3', 'Paste the link and add it. It then appears on your phone, and can take a few hours to show jobs.'),
        ],
      ),
    );
  }

  Widget _primaryButton({
    required String label,
    required bool busy,
    required VoidCallback onTap,
  }) => SizedBox(
    width: double.infinity,
    height: 48,
    child: ElevatedButton(
      onPressed: busy ? null : onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: busy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : Text(label, style: outfitMedium(fontSize: 15, color: Colors.white)),
    ),
  );

  Widget _outlineButton(
    ThemeConfig theme, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) => SizedBox(
    height: 44,
    child: OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18, color: theme.MprimaryText),
      label: Text(label, style: outfitMedium(fontSize: 14, color: theme.MprimaryText)),
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: theme.MstrokeColor),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
  );

  void _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String action,
    required Future<void> Function() onConfirm,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              onConfirm();
            },
            child: Text(action),
          ),
        ],
      ),
    );
  }
}
