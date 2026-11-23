import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class PublishJobButtons extends GetView<AddJobController> {
  const PublishJobButtons({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 48,
            child: Obx(
              () => ElevatedButton.icon(
                onPressed: controller.isLoading.value
                    ? null
                    : () {
                        controller.sendQuote.value = false;
                        controller.submitJob();
                      },
                icon: const Icon(
                  Icons.save_outlined,
                  size: 20,
                  color: Color(0xFF92400E),
                ),
                label: const Text(
                  'Save Changes',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF92400E),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFEF3C7),
                  foregroundColor: const Color(0xFF92400E),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: Color(0xFFFCD34D)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
