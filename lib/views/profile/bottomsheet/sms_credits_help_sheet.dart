import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SmsCreditsHelpSheet extends StatelessWidget {
  const SmsCreditsHelpSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(32),
          topRight: Radius.circular(32),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          // Handle/Indicator (Optional but common in design)
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.MsecondaryText,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'SMS Credits Help',
                  style: outfitMedium(fontSize: 18, color: theme.MprimaryText),
                ),
                GestureDetector(
                  onTap: () => Get.back(),
                  child: Container(
                    height: 20,
                    width: 20,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: theme.isDarkMode ? Colors.white : Colors.black,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.close,
                        color: theme.isDarkMode ? Colors.black : Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                bottom: MediaQuery.of(context).padding.bottom + 50,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFaqItem(
                    context: context,
                    question: 'How do SMS credits work?',
                    answer:
                        'Each SMS message sent to customers costs 1 credit. Credits are automatically deducted when messages are sent successfully.',
                  ),
                  _buildFaqItem(
                    context: context,
                    question: 'When do credits renew?',
                    answer:
                        'Your base credit allocation renews on the 15th of each month. Additional purchased credits never expire.',
                  ),
                  _buildFaqItem(
                    context: context,
                    question: 'What happens if I run out?',
                    answer:
                        'SMS sending will be disabled until you purchase additional credits. You\'ll receive warnings when credits are low.',
                  ),
                  _buildFaqItem(
                    context: context,
                    question: 'Can I get a refund on unused credits?',
                    answer:
                        'Purchased credits are non-refundable. However, they never expire and will roll over to the next billing period.',
                  ),
                  _buildFaqItem(
                    question: 'How are delivery failures handled?',
                    context: context,
                    answer:
                        'Credits are only deducted for successfully delivered messages. Failed messages do not consume credits.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFaqItem({
    required String question,
    required String answer,
    required BuildContext context,
  }) {
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question,
            style: outfitRegular(fontSize: 16, color: theme.MprimaryText),
          ),
          const SizedBox(height: 8),
          Text(
            answer,
            style: outfitRegular(
              fontSize: 12,
              color: theme.MsecondaryText,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
