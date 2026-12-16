import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/views/job/screen/first_job_modal.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controller/owner/HomeController.dart';
import '../controller/owner/NotificationController.dart';

class HomeScreen extends GetView<HomeController> {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final bgColor = theme.isDarkMode ? Colors.black : Colors.white;

    return FirstJobModalOverlay(
      child: Scaffold(
        backgroundColor: bgColor,
        body: SafeArea(
          child: Obx(
            () => controller.isLoading.value
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: _reveal([
                        /// ---------------- HEADER ----------------
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              margin: const EdgeInsets.only(right: 14),
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF4C8DF5),
                                    Color(0xFFA37CFF),
                                  ],
                                ),
                              ),
                              child: Text(
                                controller.userName.value.trim().isEmpty
                                    ? '?'
                                    : controller.userName.value
                                          .trim()[0]
                                          .toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    controller.greeting.value,
                                    style: TextStyle(
                                      color: theme.MsecondaryText,
                                      fontSize: 16,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    controller.userName.value,
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: theme.titleColor,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            _Pressable(
                              onTap: () => Get.toNamed(Routes.notification),
                              shell: theme,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Icon(
                                    Icons.notifications_none_rounded,
                                    color: theme.titleColor,
                                    size: 28,
                                  ),
                                  Obx(() {
                                    final unreadCount =
                                        Get.find<NotificationController>()
                                            .unreadCount;
                                    if (unreadCount == 0)
                                      return const SizedBox.shrink();
                                    return Positioned(
                                      right: -4,
                                      top: -4,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.red,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        constraints: const BoxConstraints(
                                          minWidth: 16,
                                          minHeight: 16,
                                        ),
                                        child: Center(
                                          child: Text(
                                            unreadCount > 99
                                                ? '99+'
                                                : '$unreadCount',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        /// ---------------- DATE SELECTOR CARD (GRADIENT) ----------------
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          foregroundDecoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            gradient: RadialGradient(
                              center: const Alignment(1.0, -1.0),
                              radius: 1.1,
                              colors: [
                                Colors.white.withOpacity(0.18),
                                Colors.white.withOpacity(0.0),
                              ],
                            ),
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF4C8DF5), Color(0xFFA37CFF)],
                            ),
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF4C8DF5).withOpacity(0.3),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.calendar_today_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    "Today - ${DateTime.now().day.toString().padLeft(2, '0')}/${DateTime.now().month.toString().padLeft(2, '0')}/${DateTime.now().year.toString().substring(2)}",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "${controller.metrics.value.jobsScheduledToday}",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 32,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        "Jobs Scheduled",
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        _gbp(
                                          controller
                                              .metrics
                                              .value
                                              .totalSalesExpected,
                                        ),
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 32,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        "Expected Revenue",
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        /// ---------------- STATS DATE SELECTOR ----------------
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: theme.isDarkMode
                                    ? Colors.white12
                                    : Colors.grey.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.calendar_today_rounded,
                                color: theme.titleColor,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            PopupMenuButton<String>(
                              initialValue: controller.selectedFilter.value,
                              onSelected: (val) => controller.changeFilter(val),
                              offset: const Offset(0, 45),
                              position: PopupMenuPosition.under,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              color: theme.isDarkMode
                                  ? darkblack
                                  : Colors.white,
                              elevation: 8,
                              itemBuilder: (context) =>
                                  [
                                    "Today",
                                    "Yesterday",
                                    "Last 7 Days",
                                    "Last 30 Days",
                                    "This Month",
                                    "Last Month",
                                    "Last 3 Months",
                                    "Last 6 Months",
                                    "This Year",
                                    "Last Year",
                                  ].map((e) {
                                    final isSelected =
                                        controller.selectedFilter.value == e;
                                    return PopupMenuItem<String>(
                                      value: e,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 4,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: BoxDecoration(
                                                color: isSelected
                                                    ? primary.withOpacity(0.1)
                                                    : Colors.transparent,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                isSelected
                                                    ? Icons.check_circle_rounded
                                                    : Icons
                                                          .radio_button_unchecked_rounded,
                                                size: 18,
                                                color: isSelected
                                                    ? primary
                                                    : theme
                                                          .MsecondaryText.withOpacity(
                                                        0.5,
                                                      ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Text(
                                              e,
                                              style: TextStyle(
                                                color: theme.titleColor,
                                                fontSize: 15,
                                                fontWeight: isSelected
                                                    ? FontWeight.bold
                                                    : FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    controller.selectedFilter.value,
                                    style: TextStyle(
                                      color: theme.titleColor,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: theme.titleColor,
                                    size: 24,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        /// ---------------- SUMMARY ROW ----------------
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _summaryPill(
                                Icons.check_circle_rounded,
                                "Paid Today: ${_gbp(controller.metrics.value.paidToday)}",
                                theme.isDarkMode
                                    ? const Color(0xFF0A2200)
                                    : const Color(0xFFF6FFED),
                                theme.isDarkMode
                                    ? const Color(0xFF52C41A)
                                    : const Color(0xFF389E0D),
                              ),
                              const SizedBox(width: 12),
                              _summaryPill(
                                Icons.error_outline_rounded,
                                "Overdue: ${_gbp(controller.metrics.value.overdueAmount)}",
                                theme.isDarkMode
                                    ? const Color(0xFF3E0A00)
                                    : const Color(0xFFFFF1F0),
                                theme.isDarkMode
                                    ? const Color(0xFFFF4D4F)
                                    : const Color(0xFFCF1322),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        /// ---------------- STATS GRID ----------------
                        GridView.count(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          childAspectRatio: 1.25,
                          children: [
                            _statCard(
                              context,
                              "Jobs Completed",
                              "${controller.metrics.value.jobsCompleted}",
                              controller.comparison.value.jobsCompleted.change,
                              icon: Icons.check_circle_outline_rounded,
                              iconBgColor: theme.isDarkMode
                                  ? const Color(0xFF0C4D25)
                                  : const Color(0xFFDCFCE7),
                              iconColor: const Color(0xFF16A34A),
                              loading: controller.cloudMetricsLoading.value,
                              failed: controller.cloudMetricsFailed.value,
                            ),
                            _statCard(
                              context,
                              "Revenue Invoiced",
                              _gbp(controller.metrics.value.revenueInvoiced),
                              controller
                                  .comparison
                                  .value
                                  .revenueInvoiced
                                  .change,
                              icon: Icons.check_circle_outline_rounded,
                              iconBgColor: theme.isDarkMode
                                  ? const Color(0xFF1E3A8A)
                                  : const Color(0xFFEFF6FF),
                              iconColor: const Color(0xFF2563EB),
                              loading: controller.cloudMetricsLoading.value,
                              failed: controller.cloudMetricsFailed.value,
                            ),
                            _statCard(
                              context,
                              "Quotes Sent",
                              "${controller.metrics.value.quotesSent}",
                              controller.comparison.value.quotesSent.change,
                              icon: Icons.receipt_long_rounded,
                              iconBgColor: theme.isDarkMode
                                  ? const Color(0xFF4C1D95)
                                  : const Color(0xFFFAF5FF),
                              iconColor: const Color(0xFF9333EA),
                              loading: controller.cloudMetricsLoading.value,
                              failed: controller.cloudMetricsFailed.value,
                            ),
                            _statCard(
                              context,
                              "Quotes Accepted",
                              "${controller.metrics.value.quotesAccepted}",
                              controller.comparison.value.quotesAccepted.change,
                              icon: Icons.assignment_turned_in_rounded,
                              iconBgColor: theme.isDarkMode
                                  ? const Color(0xFF064E3B)
                                  : const Color(0xFFECFDF5),
                              iconColor: const Color(0xFF059669),
                              loading: controller.cloudMetricsLoading.value,
                              failed: controller.cloudMetricsFailed.value,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        /// ---------------- TODAY'S JOBS ----------------
                        Row(
                          children: [
                            _sectionIcon(Icons.today_rounded),
                            const SizedBox(width: 8),
                            Text(
                              "Today's Jobs",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: theme.titleColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (controller.todayJobs.isEmpty)
                          _emptyState(
                            theme,
                            Icons.event_available_rounded,
                            "No jobs scheduled for today",
                          )
                        else
                          ...controller.todayJobs.map(
                            (job) => _jobItem(job, context),
                          ),

                        const SizedBox(height: 20),

                        /// ---------------- UPCOMING JOBS ----------------
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                _sectionIcon(Icons.upcoming_rounded),
                                const SizedBox(width: 8),
                                Text(
                                  "Upcoming Jobs",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: theme.titleColor,
                                  ),
                                ),
                              ],
                            ),
                            GestureDetector(
                              onTap: () => controller.navigateToUpcomingJobs(),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 6,
                                ),
                                child: Text(
                                  "View all",
                                  style: TextStyle(
                                    color: primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (controller.upcomingJobs.isEmpty)
                          _emptyState(
                            theme,
                            Icons.event_note_rounded,
                            "No upcoming jobs scheduled",
                          )
                        else
                          ...controller.upcomingJobs.map(
                            (job) => _jobItem(job, context),
                          ),

                        const SizedBox(height: 40),
                      ]),
                    ),
                  ),
          ),
        ),
      ), // Scaffold
    ); // FirstJobModalOverlay
  }

  /// ================= INTERNAL METHODS =================

  /// Sections fade and slide in one after another the first time the screen
  /// appears. Later data updates do not replay it.
  static List<Widget> _reveal(List<Widget> children) => [
    for (var i = 0; i < children.length; i++)
      _Reveal(index: i, child: children[i]),
  ];

  /// Money is always shown in pounds with pence, like the web dashboard.
  static final NumberFormat _gbpFormat = NumberFormat.currency(
    locale: 'en_GB',
    symbol: '£',
    decimalDigits: 2,
  );
  static String _gbp(num value) => _gbpFormat.format(value);

  Widget _statCard(
    BuildContext context,
    String title,
    String value,
    double changePercentage, {
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    bool loading = false,
    bool failed = false,
  }) {
    final theme = ThemeConfig(context);
    final isPositive = changePercentage >= 0;
    final changeColor = isPositive
        ? const Color(0xFF16A34A)
        : const Color(0xFFDC2626); // text-green-600 or text-red-600
    final changeText =
        "${isPositive ? '+' : ''}${changePercentage.toStringAsFixed(1)}%";
    final changeIcon = isPositive
        ? Icons.arrow_upward_rounded
        : Icons.arrow_downward_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              iconColor.withOpacity(theme.isDarkMode ? 0.10 : 0.06),
              theme.isDarkMode ? darkblack : Colors.white,
            ),
            theme.isDarkMode ? darkblack : Colors.white,
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          if (!theme.isDarkMode)
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
        ],
        border: Border.all(
          color: theme.isDarkMode ? darkStrokeColor : Colors.transparent,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(height: 10),
          // Full title, never ellipsised: shrink slightly on narrow screens.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              title,
              maxLines: 1,
              style: TextStyle(
                color: theme.isDarkMode ? Colors.white70 : Colors.black54,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const Spacer(),
          if (loading)
            _PulsingPlaceholder(
              color: theme.isDarkMode ? Colors.white24 : Colors.black12,
            )
          else
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                failed ? '—' : value,
                maxLines: 1,
                style: TextStyle(
                  color: theme.titleColor,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionIcon(IconData icon) => Container(
    padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(
      color: primary.withOpacity(0.12),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(icon, color: primary, size: 18),
  );

  Widget _emptyState(ThemeConfig theme, IconData icon, String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        children: [
          Icon(icon, size: 30, color: theme.MsecondaryText.withOpacity(0.6)),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.MsecondaryText, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _summaryPill(
    IconData icon,
    String text,
    Color bgColor,
    Color textColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: textColor.withOpacity(0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: textColor),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _jobItem(HomeJobModel job, BuildContext context) {
    final theme = ThemeConfig(context);

    Color statusColor;
    switch (job.status.toLowerCase()) {
      case 'completed':
        statusColor = successColor;
        break;
      case 'in progress':
        statusColor = warningColor;
        break;
      case 'waiting':
      case 'pending':
        statusColor = Colors.orange;
        break;
      case 'skipped':
        statusColor = Colors.red;
        break;
      default:
        statusColor = primary;
    }

    return _Pressable(
      onTap: () => Get.toNamed(Routes.jobDetails, arguments: job.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(24),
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
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.work_outline_rounded,
                    color: primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.title,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: theme.titleColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "#${job.jobid.length > 8 ? job.jobid.substring(0, 8) : job.jobid}",
                        style: TextStyle(
                          color: theme.MsecondaryText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        job.status.capitalizeFirst ?? job.status,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 14,
                      color: theme.MsecondaryText,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      controller.formatDate(
                        job.scheduledAt,
                        noTime: job.noTimeRequired,
                      ),
                      style: TextStyle(
                        color: theme.MsecondaryText,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                Text(
                  "£${job.calculateQuoteTotal().toStringAsFixed(2)}",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: theme.titleColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A softly pulsing bar shown while a value is still being fetched.
class _PulsingPlaceholder extends StatefulWidget {
  const _PulsingPlaceholder({required this.color});

  final Color color;

  @override
  State<_PulsingPlaceholder> createState() => _PulsingPlaceholderState();
}

class _PulsingPlaceholderState extends State<_PulsingPlaceholder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(_controller),
      child: Container(
        height: 28,
        width: 72,
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}

/// Fades and slides a section up once, staggered by its position.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Cap the stagger so long job lists do not wait to appear.
    final delay = Duration(milliseconds: (index.clamp(0, 9)) * 45);
    return _DelayedReveal(delay: delay, child: child);
  }
}

class _DelayedReveal extends StatefulWidget {
  const _DelayedReveal({required this.delay, required this.child});

  final Duration delay;
  final Widget child;

  @override
  State<_DelayedReveal> createState() => _DelayedRevealState();
}

class _DelayedRevealState extends State<_DelayedReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - _curve.value)),
          child: child,
        ),
      ),
    );
  }
}

/// Gives a tappable card a quick press-in feel. With [shell] it also draws the
/// round tonal button used for the notification bell.
class _Pressable extends StatefulWidget {
  const _Pressable({required this.onTap, required this.child, this.shell});

  final VoidCallback onTap;
  final Widget child;
  final ThemeConfig? shell;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    Widget content = widget.child;
    final theme = widget.shell;
    if (theme != null) {
      content = Container(
        width: 46,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: theme.McardBackground,
          shape: BoxShape.circle,
          border: Border.all(color: theme.MstrokeColor),
        ),
        child: content,
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: content,
      ),
    );
  }
}
