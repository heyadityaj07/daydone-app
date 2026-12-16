import 'package:day_done/widgets/motion.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/timesheet_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';

// ── Period type display metadata ──────────────────────────────────────────────
const _periodLabels = {
  PeriodType.weekly: 'Weekly',
  PeriodType.fortnightly: 'Fortnightly',
  PeriodType.monthly: 'Monthly',
  PeriodType.custom: 'Custom',
};

class TimesheetsView extends GetView<TimesheetController> {
  const TimesheetsView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Column(
      children: revealAll([
        // ── Top action bar ────────────────────────────────────────────────
        _buildTopBar(theme),
        const SizedBox(height: 12),

        // ── Period controls ────────────────────────────────────────────────
        _buildPeriodControls(theme, context),
        const SizedBox(height: 12),

        // ── Grid ──────────────────────────────────────────────────────────
        Expanded(
          child: Obx(() {
            if (controller.isLoading.value) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: theme.activeColor),
                    const SizedBox(height: 12),
                    Text(
                      'Loading timesheets…',
                      style: outfitRegular(
                        fontSize: 14,
                        color: theme.bodyColor,
                      ),
                    ),
                  ],
                ),
              );
            }

            if (controller.employees.isEmpty) {
              return _buildEmptyState(theme);
            }

            // Show error if custom range invalid
            if (controller.customRangeError.isNotEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    controller.customRangeError,
                    style: outfitMedium(fontSize: 14, color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            return _buildGrid(theme);
          }),
        ),
      ]),
    );
  }

  // ── Top Bar ───────────────────────────────────────────────────────────────
  Widget _buildTopBar(ThemeConfig theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Include Myself toggle (only for owners)
          if (AppPreferences.getRole() != 'manager')
            Obx(
              () => _buildTogglePill(
                label: 'Include Myself',
                value: controller.includeOwner.value,
                theme: theme,
                onChanged: controller.setIncludeOwner,
              ),
            ),
          
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                // Generate Report button
                Obx(() {
                  final loading = controller.isGeneratingPdf.value;
                  return _buildActionButton(
                    label: 'Generate Report',
                    icon: loading
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: primary,
                            ),
                          )
                        : const Icon(
                            Icons.picture_as_pdf_outlined,
                            size: 16,
                            color: primary,
                          ),
                    bgColor: primary.withOpacity(0.10),
                    textColor: primary,
                    onTap: loading ? null : controller.generatePdfReport,
                  );
                }),

                // Save All button
                Obx(() {
                  final saving = controller.isSaving.value;
                  return _buildActionButton(
                    label: saving ? 'Saving…' : 'Save All',
                    icon: saving
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.save_outlined,
                            size: 16,
                            color: Colors.white,
                          ),
                    bgColor: primary,
                    textColor: Colors.white,
                    onTap: saving ? null : controller.saveAllChanges,
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTogglePill({
    required String label,
    required bool value,
    required ThemeConfig theme,
    required Future<void> Function(bool) onChanged,
  }) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
        decoration: BoxDecoration(
          color: value ? primary.withOpacity(0.12) : theme.cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: value ? primary.withOpacity(0.4) : theme.dividerColor,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              value ? Icons.person_outlined : Icons.person_outline,
              size: 15,
              color: value ? primary : theme.bodyColor,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: outfitMedium(
                fontSize: 12,
                color: value ? primary : theme.bodyColor,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 32,
              height: 18,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                color: value ? primary : theme.dividerColor,
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required Widget icon,
    required Color bgColor,
    required Color textColor,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 6),
            Text(label, style: outfitMedium(fontSize: 13, color: textColor)),
          ],
        ),
      ),
    );
  }

  // ── Period Controls ─────────────────────────────────────────────────────────
  Widget _buildPeriodControls(ThemeConfig theme, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Obx(() {
        final type = controller.periodType.value;

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Period type pills ──────────────────────────────────────
              _buildPeriodTypePills(theme, type),
              const SizedBox(height: 12),

              // ── Date selectors + nav ───────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left: date selector(s)
                  Expanded(
                    child: type == PeriodType.custom
                        ? _buildCustomRangePicker(theme, context)
                        : _buildSingleDatePicker(theme, context, type),
                  ),

                  const SizedBox(width: 8),

                  // Right: nav arrows + label
                  Column(
                    children: [const SizedBox(height: 8), _buildNavRow(theme)],
                  ),
                ],
              ),

              // Error banner
              if (type == PeriodType.custom &&
                  controller.customRangeError.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 14,
                      color: Colors.red,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        controller.customRangeError,
                        style: outfitRegular(fontSize: 12, color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      }),
    );
  }

  Widget _buildPeriodTypePills(ThemeConfig theme, PeriodType current) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: PeriodType.values.map((type) {
          final isSelected = type == current;
          return GestureDetector(
            onTap: () => controller.setPeriodType(type),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected ? primary : theme.secondaryBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? primary : theme.dividerColor,
                ),
              ),
              child: Text(
                _periodLabels[type]!,
                style: outfitMedium(
                  fontSize: 12,
                  color: isSelected ? Colors.white : theme.bodyColor,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSingleDatePicker(
    ThemeConfig theme,
    BuildContext context,
    PeriodType type,
  ) {
    final label = 'Start date';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: outfitMedium(fontSize: 10, color: theme.bodyColor)),
        const SizedBox(height: 8),
        _DatePickerField(
          theme: theme,
          date: controller.periodStart.value,
          onPick: (d) => controller.setPeriodStart(d),
        ),
      ],
    );
  }

  Widget _buildCustomRangePicker(ThemeConfig theme, BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'From date',
                style: outfitMedium(fontSize: 10, color: theme.bodyColor),
              ),
              const SizedBox(height: 8),
              _DatePickerField(
                theme: theme,
                date: controller.customFrom.value,
                hint: 'From date',
                onPick: (d) => controller.setCustomFrom(d),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'To date',
                style: outfitMedium(fontSize: 10, color: theme.bodyColor),
              ),
              const SizedBox(height: 8),
              _DatePickerField(
                theme: theme,
                date: controller.customTo.value,
                hint: 'To date',
                onPick: (d) => controller.setCustomTo(d),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNavRow(ThemeConfig theme) {
    return Obx(() {
      final canNav =
          controller.periodType.value != PeriodType.custom ||
          controller.customRangeError.isEmpty;

      return Row(
        children: [
          _navArrow(
            Icons.chevron_left,
            theme,
            canNav ? () => controller.navigatePeriod(-1) : null,
          ),
          const SizedBox(width: 4),
          Column(
            children: [
              Icon(Icons.calendar_today_outlined, size: 14, color: primary),
              const SizedBox(height: 2),
              SizedBox(
                width: 90,
                child: Text(
                  controller.periodLabel,
                  style: outfitMedium(fontSize: 10, color: theme.titleColor),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(width: 4),
          _navArrow(
            Icons.chevron_right,
            theme,
            canNav ? () => controller.navigatePeriod(1) : null,
          ),
        ],
      );
    });
  }

  Widget _navArrow(IconData icon, ThemeConfig theme, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        opacity: onTap != null ? 1.0 : 0.3,
        duration: const Duration(milliseconds: 200),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: theme.secondaryBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 20, color: theme.bodyColor),
        ),
      ),
    );
  }

  // ── Grid ──────────────────────────────────────────────────────────────────
  Widget _buildGrid(ThemeConfig theme) {
    return Obx(() {
      final dates = controller.visibleDates;
      if (dates.isEmpty) {
        return Center(
          child: Text(
            'No dates to display.',
            style: outfitRegular(fontSize: 14, color: theme.bodyColor),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          decoration: BoxDecoration(
            color: theme.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: theme.dividerColor),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Employee col: 140, day cols: 64 each, total col: 72
                final tableWidth = 140.0 + dates.length * 64.0 + 72.0;

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: tableWidth,
                    height: constraints.maxHeight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ─ Header row ──────────────────────────────────────
                        _buildHeaderRow(dates, theme, tableWidth),

                        // ─ Employee rows ────────────────────────────────────
                        Expanded(
                          child: ListView.separated(
                            itemCount: controller.employees.length,
                            separatorBuilder: (_, __) =>
                                Divider(height: 1, color: theme.dividerColor),
                            itemBuilder: (context, index) {
                              final emp = controller.employees[index];
                              return _buildEmployeeRow(emp, theme, dates);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
    });
  }

  Widget _buildHeaderRow(
    List<DateTime> dates,
    ThemeConfig theme,
    double tableWidth,
  ) {
    return Container(
      color: theme.secondaryBg,
      width: tableWidth,
      child: Row(
        children: [
          // Employee column
          _headerCell('Employee', theme, width: 140, align: TextAlign.left),
          // Day columns
          for (final date in dates) _dayHeaderCell(date, theme),
          // Total
          _headerCell('Total', theme, width: 72, color: primary),
        ],
      ),
    );
  }

  Widget _headerCell(
    String text,
    ThemeConfig theme, {
    double width = 64,
    TextAlign align = TextAlign.center,
    Color? color,
  }) {
    return SizedBox(
      width: width,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Text(
          text,
          textAlign: align,
          style: outfitMedium(fontSize: 11, color: color ?? theme.bodyColor),
        ),
      ),
    );
  }

  Widget _dayHeaderCell(DateTime date, ThemeConfig theme) {
    final isToday = _isToday(date);
    final isFuture = controller.isFutureDate(date);
    return SizedBox(
      width: 64,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 8),
          Text(
            DateFormat('EEE').format(date).toUpperCase(),
            style: outfitMedium(
              fontSize: 10,
              color: isFuture
                  ? theme.bodyColor.withOpacity(0.4)
                  : isToday
                  ? primary
                  : theme.bodyColor,
            ),
          ),
          const SizedBox(height: 2),
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: isToday ? primary : Colors.transparent,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '${date.day}',
              style: outfitMedium(
                fontSize: 12,
                color: isFuture
                    ? theme.bodyColor.withOpacity(0.35)
                    : isToday
                    ? Colors.white
                    : theme.titleColor,
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildEmployeeRow(
    Map<String, dynamic> emp,
    ThemeConfig theme,
    List<DateTime> dates,
  ) {
    final empId = emp['id'] as String;
    final name = emp['displayName'] as String;
    final initials = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Obx(() {
      final total = controller.getTotalHours(empId);
      final isOver = total > 40;

      return Container(
        color: theme.cardBg,
        child: Row(
          children: [
            // Employee name cell (fixed 140px)
            SizedBox(
              width: 140,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: primary.withOpacity(0.15),
                      child: Text(
                        initials,
                        style: outfitMedium(fontSize: 12, color: primary),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        name,
                        style: outfitMedium(
                          fontSize: 12,
                          color: theme.titleColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Day cells
            for (int i = 0; i < dates.length; i++)
              _buildHoursCell(empId, i, dates[i], theme),

            // Total cell
            SizedBox(
              width: 72,
              child: Center(
                child: RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: total % 1 == 0
                            ? total.toInt().toString()
                            : total.toString(),
                        style: outfitMedium(
                          fontSize: 15,
                          color: isOver ? warningColor : theme.titleColor,
                        ),
                      ),
                      TextSpan(
                        text: '\nhrs',
                        style: outfitRegular(
                          fontSize: 10,
                          color: theme.bodyColor,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildHoursCell(
    String empId,
    int dayIndex,
    DateTime date,
    ThemeConfig theme,
  ) {
    final isFuture = controller.isFutureDate(date);
    final hours =
        (controller.gridData[empId]?[dayIndex]?['hours'] ?? 0.0) as double;
    final hasHours = hours > 0;

    return SizedBox(
      width: 64,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: isFuture
            // Locked placeholder for future dates
            ? Container(
                height: 38,
                decoration: BoxDecoration(
                  color: theme.secondaryBg.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.dividerColor),
                ),
                alignment: Alignment.center,
                child: Text(
                  '–',
                  style: outfitRegular(
                    fontSize: 13,
                    color: theme.bodyColor.withOpacity(0.3),
                  ),
                ),
              )
            : _HoursTextField(
                key: ValueKey('$empId-$dayIndex-$hours'),
                initialValue: hasHours ? hours.toString() : '',
                hasHours: hasHours,
                theme: theme,
                onChanged: (val) =>
                    controller.updateHours(empId, dayIndex, val),
              ),
      ),
    );
  }

  // ── Empty State ───────────────────────────────────────────────────────────
  Widget _buildEmptyState(ThemeConfig theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.people_outline,
              size: 56,
              color: theme.bodyColor.withOpacity(0.4),
            ),
            const SizedBox(height: 16),
            Text(
              'No employees found',
              style: outfitMedium(fontSize: 16, color: theme.titleColor),
            ),
            const SizedBox(height: 8),
            Text(
              'Add employees to your team to start tracking hours.',
              style: outfitRegular(fontSize: 13, color: theme.bodyColor),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }
}

// ── Date picker field widget ──────────────────────────────────────────────────
class _DatePickerField extends StatelessWidget {
  final ThemeConfig theme;
  final DateTime? date;
  final String hint;
  final ValueChanged<DateTime> onPick;

  const _DatePickerField({
    required this.theme,
    required this.date,
    required this.onPick,
    this.hint = 'Select date',
  });

  @override
  Widget build(BuildContext context) {
    final label = date != null ? DateFormat('dd MMM yyyy').format(date!) : hint;
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
          builder: (context, child) => Theme(
            data: Theme.of(context).copyWith(
              colorScheme: theme.isDarkMode
                  ? const ColorScheme.dark(primary: primary)
                  : const ColorScheme.light(primary: primary),
            ),
            child: child!,
          ),
        );
        if (picked != null) onPick(picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: theme.secondaryBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 14,
              color: date != null ? primary : theme.bodyColor,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: outfitMedium(
                  fontSize: 12,
                  color: date != null ? theme.titleColor : theme.bodyColor,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Stateful hours text field ─────────────────────────────────────────────────
class _HoursTextField extends StatefulWidget {
  final String initialValue;
  final bool hasHours;
  final ThemeConfig theme;
  final ValueChanged<String> onChanged;

  const _HoursTextField({
    super.key,
    required this.initialValue,
    required this.hasHours,
    required this.theme,
    required this.onChanged,
  });

  @override
  State<_HoursTextField> createState() => _HoursTextFieldState();
}

class _HoursTextFieldState extends State<_HoursTextField> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasHours = widget.hasHours;
    return TextField(
      controller: _ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,1}')),
      ],
      textAlign: TextAlign.center,
      style: outfitMedium(
        fontSize: 13,
        color: hasHours ? primary : widget.theme.bodyColor,
      ),
      decoration: InputDecoration(
        hintText: '0',
        hintStyle: outfitRegular(
          fontSize: 13,
          color: widget.theme.bodyColor.withOpacity(0.4),
        ),
        filled: true,
        fillColor: hasHours
            ? primary.withOpacity(0.08)
            : widget.theme.secondaryBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: hasHours
                ? primary.withOpacity(0.3)
                : widget.theme.dividerColor,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: hasHours
                ? primary.withOpacity(0.3)
                : widget.theme.dividerColor,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        isDense: true,
      ),
      onChanged: widget.onChanged,
    );
  }
}
