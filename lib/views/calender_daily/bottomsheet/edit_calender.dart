import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../controller/owner/settings/my_holidays_controller.dart';
import '../../../model/holiday_request_model.dart';

class EditHolidayScreen extends StatefulWidget {
  final HolidayRequest holiday;

  const EditHolidayScreen({super.key, required this.holiday});

  @override
  State<EditHolidayScreen> createState() => _EditHolidayScreenState();
}

class _EditHolidayScreenState extends State<EditHolidayScreen> {
  final MyHolidaysController controller = Get.find<MyHolidaysController>();

  late TextEditingController _startDateController;
  late TextEditingController _endDateController;
  late TextEditingController _reasonController;

  late DateTime _startDate;
  late DateTime _endDate;
  String _duration = "";

  @override
  void initState() {
    super.initState();
    _startDate = widget.holiday.startDate;
    _endDate = widget.holiday.endDate;
    _startDateController = TextEditingController(text: _formatDate(_startDate));
    _endDateController = TextEditingController(text: _formatDate(_endDate));
    _reasonController = TextEditingController(text: widget.holiday.note);
    _duration =
        "${widget.holiday.duration} day${int.parse(widget.holiday.duration) > 1 ? 's' : ''}";
        
    // Initial conflict check
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.checkConflictsRealTime(
        startOverride: _startDate,
        endOverride: _endDate,
        excludeHolidayId: widget.holiday.id,
      );
    });
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  void _calculateDuration() {
    final diff = _endDate.difference(_startDate).inDays;
    final days = diff + 1;
    setState(() {
      _duration = "$days day${days > 1 ? 's' : ''}";
    });
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: primaryTheme,
              onPrimary: white,
              onSurface: black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          _startDateController.text = _formatDate(picked);
          if (_endDate.isBefore(_startDate)) {
            _endDate = _startDate;
            _endDateController.text = _formatDate(_startDate);
          }
        } else {
          _endDate = picked;
          _endDateController.text = _formatDate(picked);
          if (_startDate.isAfter(_endDate)) {
            _startDate = _endDate;
            _startDateController.text = _formatDate(_endDate);
          }
        }
        _calculateDuration();
        controller.checkConflictsRealTime(
          startOverride: _startDate,
          endOverride: _endDate,
          excludeHolidayId: widget.holiday.id,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Edit Holiday",
                  style: outfitMedium(fontSize: 20, color: theme.MprimaryText),
                ),
                GestureDetector(
                  onTap: () => Get.back(),
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.MprimaryText,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      Icons.close,
                      size: 16,
                      color: theme.McardBackground,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              "Start date",
              style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => _selectDate(context, true),
              child: AbsorbPointer(
                child: TextField(
                  controller: _startDateController,
                  decoration: _inputDecoration(theme, true),
                  style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "End date",
              style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => _selectDate(context, false),
              child: AbsorbPointer(
                child: TextField(
                  controller: _endDateController,
                  decoration: _inputDecoration(theme, true),
                  style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: theme.isDarkMode
                    ? Colors.transparent
                    : const Color(0xFfECF6FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Center(
                child: Text(
                  "Duration: $_duration",
                  style: outfitMedium(fontSize: 14, color: primary),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "Reason",
              style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _reasonController,
              maxLines: 4,
              decoration: _inputDecoration(
                theme,
                false,
              ).copyWith(hintText: "Reason"),
              style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
            ),
            const SizedBox(height: 16),
            Obx(() {
              if (controller.checkingConflicts.value) {
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.isDarkMode ? darkSecondaryBackground : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                        height: 16, width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 12),
                      Text("Checking conflicts...", style: outfitRegular(fontSize: 14, color: theme.MprimaryText)),
                    ],
                  ),
                );
              } else if (controller.conflictMessage.value.isNotEmpty) {
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFEF2F2),
                    border: Border(left: BorderSide(color: Color(0xFFEF4444), width: 4)),
                    borderRadius: BorderRadius.only(topRight: Radius.circular(8), bottomRight: Radius.circular(8)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline, color: Color(0xFFDC2626), size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Conflict Detected", style: outfitBold(fontSize: 14, color: const Color(0xFF7F1D1D))),
                            const SizedBox(height: 4),
                            Text(controller.conflictMessage.value, style: outfitRegular(fontSize: 12, color: const Color(0xFFB91C1C))),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            }),
            const SizedBox(height: 24),
            Obx(
              () => Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [gradientStart, colorPrimary],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ElevatedButton(
                  onPressed: (controller.isLoading.value || 
                              controller.checkingConflicts.value || 
                              controller.conflictMessage.value.isNotEmpty)
                      ? null
                      : () {
                          controller.updateHolidayRequest(widget.holiday.id, {
                            'startDate': Timestamp.fromDate(_startDate),
                            'endDate': Timestamp.fromDate(_endDate),
                            'totalDays': int.parse(_duration.split(' ')[0]),
                            'reason': _reasonController.text,
                          });
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: controller.isLoading.value
                      ? const CircularProgressIndicator(color: white)
                      : Text(
                          "Save Changes",
                          style: outfitMedium(fontSize: 16, color: white),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: () => Get.back(),
                style: OutlinedButton.styleFrom(
                  backgroundColor: theme.isDarkMode
                      ? darkSecondaryBackground
                      : accent4,
                  side: const BorderSide(color: Colors.transparent),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  "Cancel",
                  style: outfitMedium(fontSize: 16, color: primary),
                ),
              ),
            ),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(ThemeConfig theme, bool calendarvalue) {
    return InputDecoration(
      suffixIcon: calendarvalue == true
          ? Icon(
              Icons.calendar_today_outlined,
              size: 18,
              color: theme.MsecondaryText,
            )
          : null,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: theme.MstrokeColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: theme.MstrokeColor),
      ),
    );
  }
}
