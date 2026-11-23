import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/employees_side/emp_nav_controller.dart';
import 'package:day_done/views/employes_Side/CustomersScreen.dart';
import 'package:day_done/views/employes_Side/EmployeeCertificateScreen.dart';
import 'package:day_done/views/employes_Side/ProfileEmployeeScreen.dart';
import 'package:day_done/views/employes_Side/employe_home.dart';
import 'package:day_done/views/employes_Side/employee_calendar_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class EmpNavScreen extends GetView<EmoNavController> {
  const EmpNavScreen({super.key});

  List<Widget> _getPages(bool showCerts) {
    return [
      const EmployeHome(),
      const EmployeeCalendarScreen(),
      CustomersScreen(),
      if (showCerts) EmployeeCertificateScreen(value: true),
      ProfileEmployeeScreen(),
    ];
  }

  List<BottomNavigationBarItem> _getNavItems(bool showCerts) {
    return [
      const BottomNavigationBarItem(
        icon: Icon(Icons.home_outlined),
        activeIcon: Icon(Icons.home),
        label: "Home",
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.calendar_month_outlined),
        activeIcon: Icon(Icons.calendar_month),
        label: "Calendar",
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.people_outline),
        activeIcon: Icon(Icons.people),
        label: "Customers",
      ),
      if (showCerts)
        const BottomNavigationBarItem(
          icon: Icon(Icons.verified),
          activeIcon: Icon(Icons.verified_outlined),
          label: "Certificates",
        ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.person_outline_sharp),
        activeIcon: Icon(Icons.person),
        label: "Profile",
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Obx(() {
      final showCerts = controller.showCertificatesTab;
      final pages = _getPages(showCerts);
      final navItems = _getNavItems(showCerts);

      // Safety check for index
      if (controller.currentIndex.value >= pages.length) {
        controller.currentIndex.value = 0;
      }

      return Scaffold(
        backgroundColor: theme.currentBgColor,
        body: IndexedStack(
          index: controller.currentIndex.value,
          children: pages,
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: theme.navBgColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
            child: BottomNavigationBar(
              currentIndex: controller.currentIndex.value,
              onTap: controller.changeIndex,
              type: BottomNavigationBarType.fixed,
              selectedItemColor: theme.activeColor,
              backgroundColor: theme.navBgColor,
              unselectedItemColor: theme.unselectedColor,
              selectedLabelStyle: outfitMedium(
                fontSize: 12,
                color: theme.activeColor,
              ),
              unselectedLabelStyle: outfitRegular(
                fontSize: 12,
                color: theme.unselectedColor,
              ),
              showSelectedLabels: true,
              showUnselectedLabels: true,
              elevation: 0,
              items: navItems,
            ),
          ),
        ),
      );
    });
  }
}
