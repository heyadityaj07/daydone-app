import 'package:day_done/configure/color.dart';
import 'package:flutter/material.dart';

class StatusCard extends StatefulWidget {
  final String? status;
  const StatusCard({super.key, this.status});

  @override
  State<StatusCard> createState() => _StatusCardState();
}

class _StatusCardState extends State<StatusCard> {
  Color? statusColor;
  @override
  void initState() {
    statusColor = widget.status == "Succeeded"
        ? successColor
        : widget.status == "In Progress"
        ? Colors.orange
        : colorPrimary;

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: statusColor?.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        widget.status ?? "",
        style: TextStyle(
          color: statusColor,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
