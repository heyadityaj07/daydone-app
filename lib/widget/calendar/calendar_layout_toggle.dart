import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';

enum CalendarLayout { classic, schedule }

/// Two-icon switch between the card list and the schedule (time grid) layouts.
class CalendarLayoutToggle extends StatelessWidget {
  final CalendarLayout value;
  final ValueChanged<CalendarLayout> onChanged;

  const CalendarLayoutToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: theme.MsecondaryBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _option(
            theme,
            CalendarLayout.classic,
            Icons.view_agenda_outlined,
            'List layout',
          ),
          _option(
            theme,
            CalendarLayout.schedule,
            Icons.schedule_rounded,
            'Schedule layout',
          ),
        ],
      ),
    );
  }

  Widget _option(
    ThemeConfig theme,
    CalendarLayout layout,
    IconData icon,
    String label,
  ) {
    final selected = value == layout;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(layout),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 36,
            height: 30,
            decoration: BoxDecoration(
              color: selected ? primary : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 18,
              color: selected ? white : theme.MsecondaryText,
            ),
          ),
        ),
      ),
    );
  }
}
