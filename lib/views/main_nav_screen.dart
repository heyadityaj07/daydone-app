import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/views/calender_daily/screen/Calendar_daily_screen.dart';
import 'package:day_done/views/job/screen/jobs_screen.dart';
import 'package:day_done/views/profile/screen/more_screen.dart';
import 'package:day_done/views/user-customer/screen/Users_customers_screen.dart';
import 'package:day_done/widget/app_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/owner/main_nav_controller.dart';
import 'Home.dart';

class MainNavScreen extends GetView<MainNavController> {
  MainNavScreen({super.key});

  final pages = [
    const HomeScreen(),
    JobsScreen(),
    CalendarDailyScreen(),
    UsersCustomersScreen(),
    MoreScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    // Initialize Theme configuration
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.currentBgColor,
      body: Obx(() => pages[controller.currentIndex.value]),
      bottomNavigationBar: Obx(
        () => AppNavBar(
          currentIndex: controller.currentIndex.value,
          onTap: controller.changeIndex,
          items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home_outlined),
                  activeIcon: Icon(Icons.home),
                  label: "Home",
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.work_outline),
                  activeIcon: Icon(Icons.work),
                  label: "Jobs",
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.calendar_month_outlined),
                  activeIcon: Icon(Icons.calendar_month),
                  label: "Calendar",
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.people_outline),
                  activeIcon: Icon(Icons.people),
                  label: "Users",
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.more_horiz_outlined),
                  activeIcon: Icon(Icons.more_horiz),
                  label: "More",
                ),
              ],
        ),
      ),
    );
  }
}
