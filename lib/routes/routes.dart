import 'package:day_done/controller/employees_side/Employe_home_controller.dart';
import 'package:day_done/controller/employees_side/empJob.dart';
import 'package:day_done/controller/employees_side/emp_nav_controller.dart';
import 'package:day_done/controller/employees_side/employee_certificate_controller.dart';
import 'package:day_done/controller/employees_side/employee_job_detail_controller.dart';
import 'package:day_done/controller/employees_side/employee_notification_controller.dart';
import 'package:day_done/controller/interactive_tour_controller.dart';
import 'package:day_done/controller/owner/HomeController.dart';
import 'package:day_done/controller/owner/NotificationController.dart';
import 'package:day_done/controller/owner/auth_controller/forgotpasswordcontroller.dart';
import 'package:day_done/controller/owner/auth_controller/onboardingcontroller.dart';
import 'package:day_done/controller/owner/auth_controller/signincontroller.dart';
import 'package:day_done/controller/owner/auth_controller/signup_controller.dart';
import 'package:day_done/controller/owner/calendar/calendarcontroller.dart';
import 'package:day_done/controller/owner/calendar/holiday_controller.dart';
import 'package:day_done/controller/owner/settings/calendar_sync_controller.dart';
import 'package:day_done/views/profile/screen/calendar_sync_screen.dart';
import 'package:day_done/controller/owner/customer/CustomerDetailsController.dart';
import 'package:day_done/controller/owner/customer/customer_maintenance_controller.dart';
import 'package:day_done/controller/owner/customer/customerscontroller.dart';
import 'package:day_done/controller/owner/finance/ProfitLossController.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/controller/owner/job/EditJobController.dart';
import 'package:day_done/controller/owner/job/jobs_controller.dart';
import 'package:day_done/controller/owner/job/create_job_reporting_card_controller.dart';
import 'package:day_done/controller/owner/job/first_job_modal_controller.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/controller/owner/job/job_forecast_controller.dart';
import 'package:day_done/controller/owner/job/job_reporting_card_wizard_controller.dart';
import 'package:day_done/controller/owner/job/job_reporting_cards_controller.dart';
import 'package:day_done/controller/owner/job/myjobs_controller.dart';
import 'package:day_done/controller/owner/job/view_job_reporting_card_controller.dart';
import 'package:day_done/controller/owner/main_nav_controller.dart';
import 'package:day_done/controller/owner/settings/DebtController.dart';
import 'package:day_done/controller/owner/settings/SignatureControlleremp.dart';
import 'package:day_done/controller/owner/settings/addon_discovery_controller.dart';
import 'package:day_done/controller/owner/settings/certificate_controller.dart';
import 'package:day_done/controller/owner/settings/checkyouremailcontroller.dart';
import 'package:day_done/controller/owner/settings/contact_support_controller.dart';
import 'package:day_done/controller/owner/settings/enquiries_controller.dart';
import 'package:day_done/controller/owner/settings/invoice_hub_controller.dart';
import 'package:day_done/controller/owner/settings/morecontroller.dart';
import 'package:day_done/controller/owner/settings/my_holidays_controller.dart';
import 'package:day_done/controller/owner/settings/past_employees_controller.dart';
import 'package:day_done/controller/owner/settings/settings_controller.dart';
import 'package:day_done/controller/owner/settings/user_activity_controller.dart';
import 'package:day_done/controller/owner/settings/waste_report_controller.dart';
import 'package:day_done/controller/profile/editprofilecontroller.dart';
import 'package:day_done/views/auth/auth_gate.dart';
import 'package:day_done/views/auth/check_your_email_screen.dart';
import 'package:day_done/views/auth/forgotpassword_screen.dart';
import 'package:day_done/views/auth/onboarding_screen.dart';
import 'package:day_done/views/auth/signin_screen.dart';
import 'package:day_done/views/auth/signup_screen.dart';
import 'package:day_done/views/calender_daily/screen/Calendar_daily_screen.dart';
import 'package:day_done/views/calender_daily/screen/my_holiday_screen.dart';
import 'package:day_done/views/employes_Side/CustomerDetailsScreen.dart';
import 'package:day_done/views/employes_Side/CustomerSignatureScreen.dart';
import 'package:day_done/views/employes_Side/EmpJobScreen.dart';
import 'package:day_done/views/employes_Side/Emp_nav.dart';
import 'package:day_done/views/employes_Side/EmployeeCertificateDetailScreen.dart';
import 'package:day_done/views/employes_Side/EmployeeCertificateScreen.dart';
import 'package:day_done/views/employes_Side/EngineerSignatureScreen.dart';
import 'package:day_done/views/employes_Side/employee_job_detail_screen.dart';
import 'package:day_done/views/employes_Side/employee_notification_screen.dart';
import 'package:day_done/views/finance/expenses_screen.dart';
import 'package:day_done/views/finance/profit_loss_screen.dart';
import 'package:day_done/views/job/screen/EditJobScreen.dart';
import 'package:day_done/views/job/screen/add_job_screen.dart';
import 'package:day_done/views/job/screen/job_details_screen.dart';
import 'package:day_done/views/job/screen/jobs_screen.dart';
import 'package:day_done/views/job/screen/manage_quote_templates_view.dart';
import 'package:day_done/views/job/screen/manage_task_templates_view.dart';
import 'package:day_done/views/job/screen/my_jobs_screen.dart';
import 'package:day_done/views/legal/privacy_policy_screen.dart';
import 'package:day_done/views/legal/terms_conditions_screen.dart';
import 'package:day_done/views/main_nav_screen.dart';
import 'package:day_done/views/notification_screen.dart';
import 'package:day_done/views/onboarding/splash_screen.dart';
import 'package:day_done/views/profile/certificate/certificate_form_screen.dart';
import 'package:day_done/views/profile/certificate/certificates_screen.dart';
import 'package:day_done/views/profile/certificate/create_certificate_step1_screen.dart';
import 'package:day_done/views/profile/certificate/create_certificate_step2_screen.dart';
import 'package:day_done/views/profile/certificate/create_certificate_step3_screen.dart';
import 'package:day_done/views/profile/debt/debt_list_screen.dart';
import 'package:day_done/views/profile/holiday/holiday_management_screen.dart';
import 'package:day_done/views/profile/job_forecast/view/job_forecast_screen.dart';
import 'package:day_done/views/profile/screen/addon_discovery_screen.dart';
import 'package:day_done/views/profile/screen/contact_support_screen.dart';
import 'package:day_done/views/profile/screen/create_job_reporting_card_screen.dart';
import 'package:day_done/views/profile/screen/enquiries_screen.dart';
import 'package:day_done/views/profile/screen/invoice_hub_screen.dart';
import 'package:day_done/views/profile/screen/job_reporting_card_wizard_screen.dart';
import 'package:day_done/views/profile/screen/job_reporting_cards_screen.dart';
import 'package:day_done/views/profile/screen/more_screen.dart';
import 'package:day_done/views/profile/screen/past_employees_screen.dart';
import 'package:day_done/views/profile/screen/profile_business_details_screen.dart';
import 'package:day_done/views/profile/screen/public_enquiry_form_screen.dart';
import 'package:day_done/views/profile/screen/settings_screen.dart';
import 'package:day_done/views/profile/screen/sms_credits_screen.dart';
import 'package:day_done/views/profile/screen/view_job_reporting_card_screen.dart';
import 'package:day_done/views/profile/screen/waste_report_screen.dart';
import 'package:day_done/views/upcoming_jobs_screen.dart';
import 'package:day_done/views/user-customer/screen/Users_customers_screen.dart';
import 'package:day_done/views/user-customer/screen/customer_maintenance_screen.dart';
import 'package:day_done/widget/subscription_guard.dart';
import 'package:get/get.dart';

class Routes {
  static const splash = '/splash';
  static const authGate = '/auth-gate';
  static const onboarding = '/onboarding';
  static const signIn = '/signin';
  static const signUp = '/signup';
  static const String forgotPassword = '/forgotpassword';
  static const String checkYourEmail = '/checkyouremail';
  static const String customers = '/customers';
  static const String calendar = '/calendar';
  static const mainNav = '/mainNav';
  static const empNav = '/empNav';
  static const notification = '/notification';
  static const jobs = '/jobs';
  static const addJob = '/addJob';
  static const myJob = '/myJob';
  static const editJob = '/editJob';
  static const holiday = '/holiday';
  static const more = '/more';
  static const dept = '/dept';
  static const jobForCast = '/jobForCast';
  static const customerJobDeatils = '/customerJobDeatils';
  static const employeeCertificates = '/employee-certificates';
  static const engineerSignature = '/engineersignature';
  static const customer_signature = '/customer_signature';
  static const employeeJob = '/employeeJob';
  static const String employeeJobDetail = '/employee-job-detail';
  static const smscredit = '/smscredit';
  static const jobDetails = '/jobDetails';
  static const enquire = '/enquire';
  static const contactsupport = '/contactsupport';
  static const certificates = '/certificates';
  static const holidaymanagement = '/holidaymanagement';
  static const calendarSync = '/calendarsync';
  static const profiledetailsscreen = '/profiledetailsscreen';
  static const pastemployee = '/pastemployee';
  static const employeeCertificateDetail = '/employee-certificate-detail';
  static const String employeeNotification = '/employee-notification';
  static const String upcomingJobs = '/upcomingJobs';
  static const String wasteReport = '/wasteReport';
  static const String invoiceHub = '/invoiceHub';
  static const String settings = '/settings';
  static const String publicEnquiryForm = '/publicEnquiryForm';
  static const String jobReportingCards = '/job-reporting-cards';
  static const String jobReportingCardWizard = '/job-reporting-card-wizard';
  static const String createJobReportingCard = '/create-job-reporting-card';
  static const String viewJobReportingCard = '/view-job-reporting-card';
  static const String termsConditions = '/terms-conditions';
  static const String privacyPolicy = '/privacy-policy';
  static const String employeenotification = '/employeenotification';
  static const String expenses = '/expenses';
  static const String profitLoss = '/profitLoss';
  static const String manageTaskTemplates = '/manageTaskTemplates';
  static const String manageQuoteTemplates = '/manageQuoteTemplates';
  static const String customerMaintenance = '/customer-maintenance';
  static const String addonDiscovery = '/addonDiscovery';

  static const String createCertStep1 = '/createCertStep1';
  static const String createCertStep2 = '/createCertStep2';
  static const String createCertStep3 = '/createCertStep3';
  static const String certificateForm = '/certificateForm';

  static final pages = [
    GetPage(name: splash, page: () => const SplashScreen()),
    GetPage(name: authGate, page: () => const AuthGate()),

    GetPage(
      name: onboarding,
      page: () => OnboardingScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => OnboardingController());
      }),
    ),

    GetPage(
      name: signIn,
      page: () => const SignInScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => SignInController());
      }),
    ),
    GetPage(
      name: signUp,
      page: () => const SignupScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => SignupController());
      }),
    ),

    GetPage(
      name: forgotPassword,
      page: () => const ForgotPasswordScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => ForgotPasswordController());
      }),
    ),

    GetPage(
      name: checkYourEmail,
      page: () => const CheckYourEmailScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => CheckYourEmailController());
      }),
    ),

    GetPage(
      name: customers,
      page: () => UsersCustomersScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => CustomersController());
      }),
    ),

    GetPage(
      name: calendar,
      page: () => const CalendarDailyScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => CalendarController());
      }),
    ),

    GetPage(
      name: mainNav,
      page: () => SubscriptionGuard(child: MainNavScreen()),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => MainNavController());
        Get.lazyPut(() => HomeController());
        Get.put(NotificationController());
        Get.lazyPut(() => JobsController());
        Get.lazyPut(() => CalendarController());
        Get.lazyPut(() => CustomersController());
        Get.lazyPut(() => Morecontroller());
        Get.put(UserActivityController());
        // First-job onboarding modal controller (persists while main nav is alive)
        Get.lazyPut(() => FirstJobModalController());
        Get.put(InteractiveTourController());
      }),
    ),

    GetPage(
      name: empNav,
      page: () => const SubscriptionGuard(child: EmpNavScreen()),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => EmoNavController());
        Get.lazyPut(() => EmployeHomeController());
        //  Get.lazyPut(() => EmpJobController());
        Get.lazyPut(() => CustomersController());
        Get.lazyPut(() => CertificateController());
        Get.put(UserActivityController());
      }),
    ),

    GetPage(
      name: Routes.employeeJob,
      page: () => const EmpJobScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => EmpJobController());
      }),
    ),
    GetPage(
      name: Routes.employeeJobDetail,
      page: () => const EmployeeJobDetailScreen(),
      binding: BindingsBuilder(() {
        // Delete any previously cached instance so a fresh controller is created
        // with the correct jobId. Using lazyPut caused the stale instance to run
        // onInit() before init(jobId) was called → "No job data found" on first open.
        if (Get.isRegistered<EmployeeJobDetailController>()) {
          Get.delete<EmployeeJobDetailController>(force: true);
        }
        final jobId = Get.arguments as String? ?? '';
        final ctrl = Get.put(EmployeeJobDetailController());
        ctrl.init(jobId);
      }),
    ),
    GetPage(
      name: Routes.employeeCertificates,
      page: () => const EmployeeCertificateScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => CertificateController());
      }),
    ),
    GetPage(
      name: engineerSignature,
      page: () => EngineerSignatureScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => SignatureemployeController());
      }),
    ),
    GetPage(
      name: customer_signature,
      page: () => CustomerSignatureScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => SignatureemployeController());
      }),
    ),
    GetPage(
      name: customerJobDeatils,
      page: () => CustomerDetailsScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => CustomerDetailsController());
      }),
    ),
    GetPage(
      name: dept,
      page: () => DebtListScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => DebtController());
      }),
    ),
    GetPage(
      name: jobForCast,
      page: () => JobForecastScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => JobForecastController());
      }),
    ),

    GetPage(
      name: notification,
      page: () => const NotificationScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => NotificationController());
      }),
    ),

    GetPage(
      name: jobs,
      page: () => JobsScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => JobsController());
      }),
    ),

    GetPage(
      name: addJob,
      page: () => const AddJobsScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => AddJobController());
      }),
    ),
    GetPage(
      name: myJob,
      page: () => MyJobsScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => MyJobsController());
      }),
    ),
    GetPage(
      name: editJob,
      page: () => EditJobScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => EditJobController());
      }),
    ),
    GetPage(
      name: holiday,
      page: () => MyHolidaysScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => MyHolidaysController());
      }),
    ),

    GetPage(
      name: more,
      page: () => MoreScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => Morecontroller());
      }),
    ),
    GetPage(
      name: certificates,
      page: () => CertificateScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => CertificateController());
      }),
    ),

    GetPage(name: smscredit, page: () => SmsCreditsScreen()),
    GetPage(
      name: jobDetails,
      page: () => const JobDetailsScreen(),
      binding: BindingsBuilder(() {
        if (Get.isRegistered<JobDetailsController>()) {
          Get.delete<JobDetailsController>(force: true);
        }
        Get.lazyPut(() => JobDetailsController());
      }),
    ),

    GetPage(
      name: enquire,
      page: () => const EnquiriesScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => EnquiriesController());
      }),
    ),

    GetPage(
      name: contactsupport,
      page: () => const ContactSupportScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => ContactSupportController());
      }),
    ),
    GetPage(
      name: calendarSync,
      page: () => const CalendarSyncScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => CalendarSyncController());
      }),
    ),
    GetPage(
      name: holidaymanagement,
      page: () => const HolidayManagementScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => HolidayController());
      }),
    ),

    GetPage(
      name: profiledetailsscreen,
      page: () => ProfileBusinessDetailsScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => EditProfileController());
      }),
    ),

    GetPage(
      name: pastemployee,
      page: () => PastEmployeesScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => PastEmployeesController());
      }),
    ),
    GetPage(
      name: employeeCertificateDetail,
      page: () => const EmployeeCertificateDetailScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => EmployeeCertificateController());
      }),
    ),
    GetPage(
      name: employeeNotification,
      page: () => const EmployeeNotificationScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => EmployeeNotificationController());
      }),
    ),
    GetPage(name: upcomingJobs, page: () => const UpcomingJobsScreen()),
    GetPage(
      name: wasteReport,
      page: () => const WasteReportScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => WasteReportController());
      }),
    ),
    GetPage(
      name: invoiceHub,
      page: () => const InvoiceHubScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => InvoiceHubController());
      }),
    ),
    GetPage(name: expenses, page: () => const ExpensesScreen()),
    GetPage(
      name: profitLoss,
      page: () => const ProfitLossScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => ProfitLossController());
      }),
    ),
    GetPage(
      name: settings,
      page: () => const SettingsScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => SettingsController());
      }),
    ),
    GetPage(
      name: publicEnquiryForm,
      page: () => const PublicEnquiryFormScreen(),
    ),
    GetPage(name: termsConditions, page: () => const TermsConditionsScreen()),
    GetPage(name: privacyPolicy, page: () => const PrivacyPolicyScreen()),
    GetPage(
      name: employeenotification,
      page: () => const EmployeeNotificationScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => EmployeeNotificationController());
      }),
    ),
    GetPage(
      name: createCertStep1,
      page: () => const CreateCertificateStep1Screen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => CertificateController());
      }),
    ),
    GetPage(
      name: createCertStep2,
      page: () => const CreateCertificateStep2Screen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => CertificateController());
      }),
    ),
    GetPage(
      name: createCertStep3,
      page: () => const CreateCertificateStep3Screen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => CertificateController());
      }),
    ),
    GetPage(
      name: certificateForm,
      page: () => CertificateFormScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => CertificateController());
      }),
    ),
    GetPage(
      name: jobReportingCards,
      page: () => const JobReportingCardsScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => JobReportingCardsController());
      }),
    ),
    GetPage(
      name: jobReportingCardWizard,
      page: () => const JobReportingCardWizardScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => JobReportingCardWizardController());
      }),
    ),
    GetPage(
      name: createJobReportingCard,
      page: () => const CreateJobReportingCardScreen(),
      binding: BindingsBuilder(() {
        final args = Get.arguments as Map<String, dynamic>?;
        final editId = args?['editCardId'] as String?;
        Get.lazyPut(() => CreateJobReportingCardController(editCardId: editId));
      }),
    ),
    GetPage(
      name: viewJobReportingCard,
      page: () => const ViewJobReportingCardScreen(),
      binding: BindingsBuilder(() {
        final args = Get.arguments as Map<String, dynamic>?;
        final cardId = args?['cardId'] as String?;
        Get.lazyPut(() => ViewJobReportingCardController(cardId: cardId));
      }),
    ),
    GetPage(
      name: manageTaskTemplates,
      page: () => const ManageTaskTemplatesView(),
    ),
    GetPage(
      name: manageQuoteTemplates,
      page: () => const ManageQuoteTemplatesView(),
    ),
    GetPage(
      name: customerMaintenance,
      page: () => const CustomerMaintenanceScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => CustomerMaintenanceController());
      }),
    ),
    GetPage(
      name: addonDiscovery,
      page: () => const AddonDiscoveryScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => AddonDiscoveryController());
      }),
    ),
  ];
}
