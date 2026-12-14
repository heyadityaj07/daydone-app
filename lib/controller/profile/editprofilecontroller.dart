import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:day_done/configure/api_config.dart';
import 'package:day_done/configure/color.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../configure/custom_snackbar.dart';
import '../../configure/frontfamily.dart';
import '../../configure/theme_helper.dart';
import '../../offlinedata/sharepreferencedata.dart';
import '../../services/xero_service.dart';
import '../../views/job/widget/dialogs/deleting_progress_dialog.dart';
import '../../views/profile/screen/stripe_webview_screen.dart';
import '../owner/NotificationController.dart' as daydone;

class EditProfileController extends GetxController with WidgetsBindingObserver {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();
  StreamSubscription? _tenantSubscription;
  StreamSubscription? _userSubscription;

  var userName = "".obs;
  var userEmail = "".obs;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController quoteValidityController = TextEditingController();
  final TextEditingController quoteReminderDaysController =
      TextEditingController();
  final TextEditingController invoiceReminderDaysController =
      TextEditingController();

  var businessName = "".obs;
  var businessPhone = "".obs;
  var address = "".obs;
  var logoUrl = "".obs;
  var selectedImage = Rxn<File>();
  var isLoading = false.obs;

  // Bank Details
  var accountName = "".obs;
  var bankName = "".obs;
  var accountNumber = "".obs;
  var sortCode = "".obs;

  // VAT Settings
  var isVatRegistered = false.obs;
  var vatNumber = "".obs;
  var defaultVatRate = 0.0.obs;
  var pricesIncludeVat = false.obs;

  // Stripe
  var stripeAccountId = "".obs;
  var isStripeConnected = false.obs;
  var isPaymentLoading = false.obs;
  var isProfileSaving = false.obs;
  var stripeStatus = "".obs;
  var stripeChargesEnabled = false.obs;
  var stripePayoutsEnabled = false.obs;
  var stripeCountry = "".obs;
  var stripeConnectedOn = "".obs;

  final TextEditingController accountNameController = TextEditingController();
  final TextEditingController bankNameController = TextEditingController();
  final TextEditingController accountNumberController = TextEditingController();
  final TextEditingController sortCodeController = TextEditingController();
  final TextEditingController vatNumberController = TextEditingController();
  final TextEditingController defaultVatRateController =
      TextEditingController();

  var currentThemeMode = ThemeMode.system.obs;

  void loadThemeMode() {
    String modeStr = AppPreferences.getThemeMode();
    switch (modeStr) {
      case 'light':
        currentThemeMode.value = ThemeMode.light;
        break;
      case 'dark':
        currentThemeMode.value = ThemeMode.dark;
        break;
      default:
        currentThemeMode.value = ThemeMode.system;
    }
  }

  Future<void> updateThemeMode(ThemeMode mode) async {
    currentThemeMode.value = mode;
    String modeStr = 'system';
    if (mode == ThemeMode.light) modeStr = 'light';
    if (mode == ThemeMode.dark) modeStr = 'dark';

    await AppPreferences.setThemeMode(modeStr);
    Get.changeThemeMode(mode);
    update();
  }

  // Accounting Software
  var accountingProvider = "".obs;
  var isAccountingLoading = false.obs;
  var isAccountingConnected = false.obs;
  var accountingAutoSync = false.obs;
  var accountingSyncInvoicesOnly = false.obs;
  var accountingSyncCustomers = true.obs;
  var accountingSyncProducts = true.obs;
  var accountingSyncPayments = true.obs;
  var accountingInvoicePrefix = "INV-".obs;
  var accountingQuotePrefix = "QT-".obs;
  var accountingPaymentFeesEnabled = false.obs;
  var accountingPaymentPercentageFee = 0.0.obs;
  var accountingPaymentFixedFee = 0.0.obs;
  var accountingPaymentAccountCode = "".obs;
  var accountingPaymentAccountId = "".obs;
  var accountingPaymentAccountName = "".obs;
  var accountingExpenseAccountCode = "".obs;
  /// Why the saved Xero payment account cannot be relied on, or empty.
  var xeroPaymentAccountWarning = ''.obs;
  String _xeroOrganisationId = '';
  String _xeroAccountCheckKey = '';
  DateTime? _xeroAccountCheckedAt;
  String _xeroCheckedAccountName = '';
  bool _isCheckingXeroAccount = false;
  var accountingIntegrationError = "".obs;
  var accountingLastSyncedAt = "".obs;

  // Subscription Details
  var paymentMethod = "".obs;
  var nextBillingDate = "".obs;
  var expiresAt = "".obs;

  // MailerLite Marketing
  var isMailerLiteConnected = false.obs;
  var connectingProvider =
      "".obs; // To track which accounting/marketing provider is connecting
  var mailerLiteSyncEnquiries = true.obs;
  var mailerLiteSyncCustomers = true.obs;
  var mailerLiteSyncUsers = true.obs;

  // UI State
  var selectedTab = 0.obs;

  var quoteValidityDays = 30.obs;

  // Notification Preferences
  var notifyQuoteOpened = true.obs;
  var notifyInvoiceOpened = true.obs;
  var notifyJobStatus = true.obs;
  var notifyQuoteAccepted = true.obs;
  var notifyPaymentStatusChanged = true.obs;
  var notifyJobOverdue = true.obs;

  // Communication Preferences
  var quoteEmail = true.obs;
  var quoteSms = true.obs;
  var invoiceEmail = true.obs;
  var invoiceSms = true.obs;
  var reminderEmail = true.obs;
  var reminderSms = false.obs;

  // Automatic Reminders
  var quoteRemindersEnabled = false.obs;
  var quoteReminderDays = <int>[3].obs;
  var quoteReminderEmail = true.obs;
  var quoteReminderSms = false.obs;

  var invoiceRemindersEnabled = false.obs;
  var invoiceReminderEmail = true.obs;
  var invoiceReminderSms = true.obs;

  // Automation Settings
  var sendInvoiceOnComplete = true.obs;
  var bookingConfirmationEnabled = false.obs;
  var bookingConfirmationEmail = true.obs;
  var bookingConfirmationSms = false.obs;

  // 24HR Job Reminders
  var jobRemindersEnabled = false.obs;
  var jobReminderEmail = true.obs;
  var jobReminderSms = false.obs;

  var employeeCount = 0.obs;
  var employeeLimit = 0.obs;
  var createdAt = "".obs;
  var accountType = "".obs;
  var invoiceReminderDays = <int>[7].obs;
  var isTrial = false.obs;
  var planType = "".obs;
  // Nested Data Maps
  var automationSettings = <String, dynamic>{}.obs;
  var reminderSettings = <String, dynamic>{}.obs;
  var communicationPreferences = <String, dynamic>{}.obs;

  // Certificate Settings Show forms flags
  final RxBool showEngineerForm = false.obs;
  final RxBool showApplianceForm = false.obs;

  // Existing settings from React code
  final RxString certBusinessCode = "DD".obs;
  final RxString certGasSafeNumber = "".obs;
  final RxList<Map<String, dynamic>> certEngineers =
      <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> certApplianceTypes =
      <Map<String, dynamic>>[
        {'id': 1, 'type': 'Boiler', 'category': 'gas'},
        {'id': 2, 'type': 'Cooker', 'category': 'gas'},
        {'id': 3, 'type': 'Gas Fire', 'category': 'gas'},
        {'id': 4, 'type': 'Water Heater', 'category': 'gas'},
      ].obs;

  final RxBool certEmailAutoSendOnCompletion = true.obs;
  final RxBool certEmailCcOwner = true.obs;
  final RxString certEmailSubject =
      'Your {certificateType} Certificate - {certificateNumber}'.obs;
  final RxString certEmailBody =
      '''Dear {customerName},

Please find attached your {certificateType} certificate.

Certificate Number: {certificateNumber}
Inspection Date: {inspectionDate}
Engineer: {engineerName}

If you have any questions, please don't hesitate to contact us.

Best regards,
{companyName}'''
          .obs;

  // New Engineer inputs
  final TextEditingController newEngineerNameController =
      TextEditingController();
  final TextEditingController newEngineerRegNumberController =
      TextEditingController();
  final TextEditingController newEngineerEmailController =
      TextEditingController();

  // New Appliance inputs
  final TextEditingController newApplianceTypeController =
      TextEditingController();
  final RxString newApplianceCategory = 'gas'.obs;

  // Root level settings text fields
  final TextEditingController certBusinessCodeController =
      TextEditingController(text: "DD");
  final TextEditingController certGasSafeNumberController =
      TextEditingController();
  final TextEditingController certEmailSubjectController =
      TextEditingController(
        text: "Your {certificateType} Certificate - {certificateNumber}",
      );
  final TextEditingController certEmailBodyController = TextEditingController(
    text:
        "Dear {customerName},\n\nPlease find attached your {certificateType} certificate.\n\nCertificate Number: {certificateNumber}\nInspection Date: {inspectionDate}\nEngineer: {engineerName}\n\nIf you have any questions, please don't hesitate to contact us.\n\nBest regards,\n{companyName}",
  );

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    final args = Get.arguments;
    if (args is Map && args['tab'] is int) selectedTab.value = args['tab'];
    userName.value = AppPreferences.getDisplayName() ?? "";
    userEmail.value = AppPreferences.getEmail() ?? "";
    loadThemeMode();
    startTenantListener();
    startUserListener();
    fetchCertificateSettings();
    _handleStripeRedirect();
  }

  void _handleIncomingUri(Uri uri) {
    // Convert query parameters to GetX-friendly format if needed
    final Map<String, String> params = Map.from(uri.queryParameters);

    if (params.containsKey('stripe')) {
      _processStripeParams(params);
    }
  }

  void _processStripeParams(Map<String, String> params) {
    log("Processing Stripe params from Deep Link: $params");
    if (params['stripe'] == 'success') {
      AppSnackbar().show(
        title: "Stripe Connected",
        message: "Your Stripe account has been successfully connected.",
        type: SnackType.success,
      );
      fetchTenantData();
    } else if (params['stripe'] == 'refresh') {
      AppSnackbar().show(
        title: "Stripe Setup",
        message: "Please complete your Stripe setup.",
        type: SnackType.warning,
      );
    } else if (params['stripe'] == 'error') {
      final message =
          params['message'] ?? "An error occurred during Stripe setup.";
      AppSnackbar().show(
        title: "Stripe Error",
        message: Uri.decodeComponent(message),
        type: SnackType.error,
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Give GetX a moment to parse the new deep link parameters
      Future.delayed(const Duration(milliseconds: 500), () {
        _handleStripeRedirect();
        fetchTenantData();
      });
    }
  }

  void _handleStripeRedirect() {
    // Get parameters works for both route params and query params in GetX
    final params = Get.parameters;
    log("Handling Stripe redirect with params: $params");

    if (params['stripe'] == 'success') {
      log("Stripe Success detected");
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppSnackbar().show(
          title: "Stripe Connected",
          message: "Your Stripe account has been successfully connected.",
          type: SnackType.success,
        );
      });
    } else if (params['stripe'] == 'refresh') {
      log("Stripe Refresh detected");
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppSnackbar().show(
          title: "Stripe Setup",
          message: "Please complete your Stripe setup.",
          type: SnackType.warning,
        );
      });
    } else if (params['stripe'] == 'error') {
      log("Stripe Error detected: ${params['message']}");
      final message =
          params['message'] ?? "An error occurred during Stripe setup.";
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppSnackbar().show(
          title: "Stripe Error",
          message: Uri.decodeComponent(message),
          type: SnackType.error,
        );
      });
    } else {
      log("No Stripe params found or already handled");
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _tenantSubscription?.cancel();
    _userSubscription?.cancel();

    nameController.dispose();

    phoneController.dispose();
    addressController.dispose();
    quoteValidityController.dispose();
    quoteReminderDaysController.dispose();
    invoiceReminderDaysController.dispose();
    accountNameController.dispose();
    bankNameController.dispose();
    accountNumberController.dispose();
    sortCodeController.dispose();
    vatNumberController.dispose();
    defaultVatRateController.dispose();
    newEngineerNameController.dispose();
    newEngineerRegNumberController.dispose();
    newEngineerEmailController.dispose();
    newApplianceTypeController.dispose();
    certBusinessCodeController.dispose();
    certGasSafeNumberController.dispose();
    certEmailSubjectController.dispose();
    certEmailBodyController.dispose();
    super.onClose();
  }

  void startTenantListener() {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      log("Cannot start tenant listener: No tenantId found");
      return;
    }

    log("Starting tenant listener for: $tenantId");
    _tenantSubscription?.cancel();
    _tenantSubscription = _db
        .collection('tenants')
        .doc(tenantId)
        .snapshots()
        .listen(
          (doc) {
            if (doc.exists) {
              log("Tenant data received for: $tenantId");
              _parseTenantData(doc.data() as Map<String, dynamic>);
            }
          },
          onError: (e) {
            log("Tenant Listener Error: $e");
            // Attempt to restart listener after a delay if it's a common error
            Future.delayed(
              const Duration(seconds: 5),
              () => startTenantListener(),
            );
          },
        );
  }

  void startUserListener() {
    String? userId = AppPreferences.getUserId();
    if (userId == null || userId.isEmpty) return;

    _userSubscription?.cancel();
    _userSubscription = _db.collection('users').doc(userId).snapshots().listen((
      doc,
    ) {
      if (doc.exists) {
        var data = doc.data() as Map<String, dynamic>;
        String firestoreName = data['fullName'] ?? data['name'] ?? "";
        if (firestoreName.isNotEmpty) {
          userName.value = firestoreName;
          AppPreferences.setDisplayName(firestoreName);
        }
        userEmail.value = data['email'] ?? AppPreferences.getEmail() ?? "";

        if (data['createdAt'] != null) {
          Timestamp timestamp = data['createdAt'];
          createdAt.value = DateFormat(
            'd MMMM yyyy',
          ).format(timestamp.toDate());
        }
      }
    }, onError: (e) => log("User Listener Error: $e"));
  }

  Future<void> fetchTenantData({bool forceServer = false}) async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    isLoading.value = true;
    try {
      DocumentSnapshot doc = forceServer
          ? await _db
                .collection('tenants')
                .doc(tenantId)
                .get(const GetOptions(source: Source.server))
          : await _db.collection('tenants').doc(tenantId).get();
      if (doc.exists) {
        _parseTenantData(doc.data() as Map<String, dynamic>);
      }
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to fetch profile: $e",
        type: SnackType.error,
      );
      debugPrint('Failed to fetch profile: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void _parseTenantData(Map<String, dynamic> data) {
    try {
      String dbName = data['businessName'] ?? "";
      if (nameController.text == businessName.value) {
        nameController.text = dbName;
      }
      businessName.value = dbName;

      String dbPhone =
          (data['phone'] != null && data['phone'].toString().isNotEmpty)
          ? data['phone']
          : "";
      if (phoneController.text == businessPhone.value) {
        phoneController.text = dbPhone;
      }
      businessPhone.value = dbPhone;

      String dbAddress = data['address'] ?? "";
      if (addressController.text == address.value) {
        addressController.text = dbAddress;
      }
      address.value = dbAddress;
      logoUrl.value = data['logoUrl'] ?? "";

      // Dynamically fetch actual employee count to prevent out-of-sync issues
      // Include both active users and pending invites to match web count
      Future.wait([
            _db
                .collection('invites')
                .where('tenantId', isEqualTo: AppPreferences.getTenantId())
                .get(),
          ])
          .then((snaps) {
            employeeCount.value = snaps[0].docs.length + snaps[1].docs.length;
          })
          .catchError((e) {
            employeeCount.value = data['employeeCount'] ?? 0;
          });

      employeeLimit.value = data['employeeLimit'] ?? 0;
      accountType.value = "Business ${AppPreferences.getRole() ?? ""}";
      planType.value = data['planType'] ?? "Free";
      isTrial.value = data['planType'] == "trial";

      if (data['createdAt'] != null &&
          (AppPreferences.getRole() == 'owner' || createdAt.value.isEmpty)) {
        Timestamp timestamp = data['createdAt'];
        createdAt.value = DateFormat('d MMMM yyyy').format(timestamp.toDate());
      }
    } catch (e) {
      log("Error parsing basic tenant data: $e");
    }

    try {
      int parsedDays = 30;
      if (data['quoteValidityDays'] != null) {
        if (data['quoteValidityDays'] is int) {
          parsedDays = data['quoteValidityDays'];
        } else if (data['quoteValidityDays'] is String) {
          parsedDays = int.tryParse(data['quoteValidityDays']) ?? 30;
        }
      }
      quoteValidityDays.value = parsedDays;
      quoteValidityController.text = quoteValidityDays.value.toString();

      // Bank Details
      Map<String, dynamic>? bankDetails =
          data['bankDetails'] as Map<String, dynamic>?;
      accountName.value =
          (bankDetails?['accountName'] ?? data['accountName'] ?? "").toString();
      bankName.value = (bankDetails?['bankName'] ?? data['bankName'] ?? "")
          .toString();
      accountNumber.value =
          (bankDetails?['accountNumber'] ?? data['accountNumber'] ?? "")
              .toString();
      sortCode.value = (bankDetails?['sortCode'] ?? data['sortCode'] ?? "")
          .toString();

      accountNameController.text = accountName.value;
      bankNameController.text = bankName.value;
      accountNumberController.text = accountNumber.value;
      sortCodeController.text = sortCode.value;
    } catch (e) {
      log("Error parsing bank details: $e");
    }

    // VAT Settings
    Map<String, dynamic>? vatSettings =
        data['vatSettings'] as Map<String, dynamic>?;
    isVatRegistered.value =
        vatSettings?['enabled'] ??
        vatSettings?['isVatRegistered'] ??
        data['isVatRegistered'] ??
        false;
    vatNumber.value = (vatSettings?['vatNumber'] ?? data['vatNumber'] ?? "")
        .toString();
    defaultVatRate.value =
        (vatSettings?['defaultRate'] ??
                vatSettings?['defaultVatRate'] ??
                data['defaultVatRate'] ??
                0.0)
            .toDouble();
    pricesIncludeVat.value =
        vatSettings?['pricesIncludeVAT'] ??
        vatSettings?['pricesIncludeVat'] ??
        data['pricesIncludeVat'] ??
        true;

    vatNumberController.text = vatNumber.value;
    defaultVatRateController.text = defaultVatRate.value.toString();

    // Additional tenant data
    automationSettings.value = data['automationSettings'] ?? {};
    reminderSettings.value = data['reminderSettings'] ?? {};
    communicationPreferences.value = data['communicationPreferences'] ?? {};

    // Stripe
    Map<String, dynamic>? stripeData = data['stripe'] as Map<String, dynamic>?;
    stripeAccountId.value =
        (stripeData?['accountId'] ?? data['stripeAccountId'] ?? "").toString();
    isStripeConnected.value =
        stripeData != null || (data['isStripeConnected'] ?? false);
    stripeStatus.value =
        (stripeData?['chargesEnabled'] == true &&
            stripeData?['payoutsEnabled'] == true)
        ? "active"
        : "pending";
    stripeChargesEnabled.value = stripeData?['chargesEnabled'] ?? false;
    stripePayoutsEnabled.value = stripeData?['payoutsEnabled'] ?? false;
    stripeCountry.value =
        (stripeData?['country'] ?? data['stripeCountry'] ?? "").toString();

    if (stripeData?['createdAt'] != null) {
      Timestamp ts = stripeData!['createdAt'];
      stripeConnectedOn.value = DateFormat('d MMMM yyyy').format(ts.toDate());
    } else if (data['stripeConnectedOn'] != null) {
      Timestamp ts = data['stripeConnectedOn'];
      stripeConnectedOn.value = DateFormat('d MMMM yyyy').format(ts.toDate());
    }

    // Subscription/Payment Method
    paymentMethod.value = data['paymentMethod'] ?? "";
    if (data['nextBilling'] != null) {
      Timestamp nb = data['nextBilling'] is Timestamp
          ? data['nextBilling']
          : (data['nextBillingDate'] is Timestamp
                ? data['nextBillingDate']
                : null);
      nextBillingDate.value = DateFormat('d MMMM yyyy').format(nb.toDate());
    }
    if (data['expiresAt'] != null) {
      DateTime? date;

      if (data['expiresAt'] is Timestamp) {
        date = (data['expiresAt'] as Timestamp).toDate();
      } else if (data['expiresAt'] is int) {
        date = DateTime.fromMillisecondsSinceEpoch(
          (data['expiresAt'] as int) * 1000,
        );
      }

      if (date != null) {
        expiresAt.value = DateFormat('d MMMM yyyy').format(date);
      }
    }

    // Accounting Integration
    if (data['accountingIntegration'] != null) {
      var acc = data['accountingIntegration'] as Map<String, dynamic>;
      accountingProvider.value = acc['provider'] ?? "";
      isAccountingConnected.value = acc['connected'] ?? false;
      accountingAutoSync.value = acc['autoSync'] ?? false;
      accountingSyncInvoicesOnly.value = acc['syncInvoicesOnly'] ?? false;
      accountingIntegrationError.value = acc['error']?.toString() ?? "";
      _xeroOrganisationId = acc['tenantId']?.toString() ?? "";

      var settings = acc['settings'] as Map<String, dynamic>? ?? {};
      accountingSyncCustomers.value = settings['syncCustomers'] ?? true;
      accountingSyncProducts.value = settings['syncProducts'] ?? true;
      accountingSyncPayments.value = settings['syncPayments'] ?? true;
      accountingInvoicePrefix.value = settings['invoicePrefix'] ?? "INV-";
      accountingQuotePrefix.value = settings['quotePrefix'] ?? "QT-";
      accountingPaymentAccountCode.value =
          settings['paymentAccountCode']?.toString() ?? "";
      accountingPaymentAccountId.value =
          settings['paymentAccountId']?.toString() ?? "";
      accountingPaymentAccountName.value =
          settings['paymentAccountName']?.toString() ?? "";

      checkXeroPaymentAccount();

      var fees = (acc['paymentFees'] as Map<String, dynamic>?) ??
          (settings['paymentFees'] as Map<String, dynamic>?) ??
          {};
      accountingPaymentFeesEnabled.value = fees['enabled'] ?? false;
      accountingExpenseAccountCode.value =
          fees['expenseAccountCode']?.toString() ?? "";
      accountingPaymentPercentageFee.value = (fees['percentageFee'] ?? 0.0)
          .toDouble();
      accountingPaymentFixedFee.value = (fees['fixedFee'] ?? 0.0).toDouble();
      if (acc['lastSyncedAt'] != null && acc['lastSyncedAt'] is Timestamp) {
        Timestamp ts = acc['lastSyncedAt'];
        accountingLastSyncedAt.value = DateFormat(
          'd MMMM yyyy',
        ).format(ts.toDate());
      } else {
        accountingLastSyncedAt.value = "Never";
      }
    } else {
      accountingProvider.value = "";
      isAccountingConnected.value = false;
      checkXeroPaymentAccount();
    }

    // Parse communication preferences
    if (data['communicationPreferences'] != null) {
      var prefs = data['communicationPreferences'] as Map<String, dynamic>;

      if (prefs['quote'] != null) {
        quoteEmail.value = prefs['quote']['email'] ?? true;
        quoteSms.value = prefs['quote']['sms'] ?? false;
      } else {
        quoteEmail.value = prefs['quoteEmail'] ?? true;
        quoteSms.value = prefs['quoteSms'] ?? false;
      }

      if (prefs['invoice'] != null) {
        invoiceEmail.value = prefs['invoice']['email'] ?? true;
        invoiceSms.value = prefs['invoice']['sms'] ?? false;
      } else {
        invoiceEmail.value = prefs['invoiceEmail'] ?? true;
        invoiceSms.value = prefs['invoiceSms'] ?? false;
      }

      if (prefs['reminder'] != null) {
        reminderEmail.value = prefs['reminder']['email'] ?? true;
        reminderSms.value = prefs['reminder']['sms'] ?? false;
      } else {
        reminderEmail.value = prefs['reminderEmail'] ?? true;
        reminderSms.value = prefs['reminderSms'] ?? false;
      }
    }

    // Parse reminder settings
    if (data['reminderSettings'] != null) {
      var settings = data['reminderSettings'] as Map<String, dynamic>;
      reminderSettings.value = settings;

      if (settings['quote'] != null) {
        quoteRemindersEnabled.value = settings['quote']['enabled'] ?? false;
        quoteReminderDays.value = _normalizeReminderDays(
          settings['quote']['days'],
          defaultDays: [3],
        );
        quoteReminderEmail.value = settings['quote']['email'] ?? true;
        quoteReminderSms.value = settings['quote']['sms'] ?? false;
      } else {
        quoteReminderDays.value = [3];
      }
      if (settings['invoice'] != null) {
        invoiceRemindersEnabled.value = settings['invoice']['enabled'] ?? false;
        invoiceReminderDays.value = _normalizeReminderDays(
          settings['invoice']['days'],
          defaultDays: [7],
        );
        invoiceReminderEmail.value = settings['invoice']['email'] ?? true;
        invoiceReminderSms.value = settings['invoice']['sms'] ?? false;
      } else {
        invoiceReminderDays.value = [7];
      }
    } else {
      quoteReminderDays.value = [3];
      invoiceReminderDays.value = [7];
    }

    // Parse notification preferences
    // Parse notification preferences (with fallbacks for web/legacy sync)
    final notifData =
        data['notificationPreferences'] ??
        data['notifications'] ??
        data['notification_preferences'] ??
        {};
    if (notifData is Map) {
      notifyQuoteOpened.value =
          notifData['quoteOpened'] ?? notifData['quote_opened'] ?? true;
      notifyInvoiceOpened.value =
          notifData['invoiceOpened'] ?? notifData['invoice_opened'] ?? true;
      notifyJobStatus.value =
          notifData['jobStatusChanged'] ??
          notifData['job_status_changed'] ??
          true;
      notifyQuoteAccepted.value =
          notifData['quoteAcceptedDeclined'] ??
          notifData['quote_accepted_declined'] ??
          true;
      notifyPaymentStatusChanged.value =
          notifData['paymentStatusChanged'] ??
          notifData['paymentStatus'] ??
          notifData['paymentReceived'] ??
          notifData['payment_received'] ??
          true;
      notifyJobOverdue.value =
          notifData['jobOverdue'] ?? notifData['job_overdue'] ?? true;
      AppPreferences.setShowOverdueNotifications(notifyJobOverdue.value);
      if (Get.isRegistered<daydone.NotificationController>()) {
        Get.find<daydone.NotificationController>().showOverdue.value =
            notifyJobOverdue.value;
      }
    }

    // Parse automation settings
    if (data['automationSettings'] != null) {
      var autoSet = data['automationSettings'] as Map<String, dynamic>;
      sendInvoiceOnComplete.value = autoSet['sendInvoiceOnComplete'] ?? true;
      if (autoSet['bookingConfirmation'] != null) {
        bookingConfirmationEnabled.value =
            autoSet['bookingConfirmation']['enabled'] ?? false;
        bookingConfirmationEmail.value =
            autoSet['bookingConfirmation']['email'] ?? true;
        bookingConfirmationSms.value =
            autoSet['bookingConfirmation']['sms'] ?? false;
      }
    }

    // Parse job reminder settings
    if (data['jobReminderSettings'] != null) {
      var jobRemSet = data['jobReminderSettings'] as Map<String, dynamic>;
      jobRemindersEnabled.value = jobRemSet['enabled'] ?? false;
      jobReminderEmail.value = jobRemSet['notifyEmail'] ?? true;
      jobReminderSms.value = jobRemSet['notifySMS'] ?? false;
    }

    // MailerLite Integration
    if (data['mailerLiteSettings'] != null) {
      var ml = data['mailerLiteSettings'] as Map<String, dynamic>;
      isMailerLiteConnected.value = ml['connected'] ?? false;
      mailerLiteSyncEnquiries.value = ml['syncEnquiries'] ?? true;
      mailerLiteSyncCustomers.value = ml['syncCustomers'] ?? true;
      mailerLiteSyncUsers.value = ml['syncUsers'] ?? true;
    }
  }

  String calculatePreviewDate(String value) {
    if (value.isEmpty) return "";
    int? days = int.tryParse(value);
    if (days != null) {
      DateTime now = DateTime.now();
      DateTime validityDate = now.add(Duration(days: days));
      return DateFormat('d MMMM yyyy').format(validityDate);
    }
    return "";
  }

  Future<void> pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image != null) {
        selectedImage.value = File(image.path);
      }
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to pick image: $e",
        type: SnackType.error,
      );
    }
  }

  Future<String?> uploadLogo(String tenantId) async {
    if (selectedImage.value == null) return logoUrl.value;

    try {
      String fileName =
          "tenant-logos/$tenantId-${DateTime.now().millisecondsSinceEpoch}.jpg";
      Reference ref = _storage.ref().child(fileName);
      UploadTask uploadTask = ref.putFile(selectedImage.value!);
      TaskSnapshot snapshot = await uploadTask.timeout(
        const Duration(seconds: 25),
      );
      return await snapshot.ref.getDownloadURL().timeout(
        const Duration(seconds: 15),
      );
    } catch (e) {
      debugPrint("Error uploading logo: $e");
      AppSnackbar().show(
        title: "Upload Warning",
        message: "Failed to upload logo image: $e",
        type: SnackType.error,
      );
      return null;
    }
  }

  Future<void> updateProfile() async {
    if (nameController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty ||
        addressController.text.trim().isEmpty) {
      AppSnackbar().show(
        title: "Error",
        message: "Business Name, Phone, and Address are required",
        type: SnackType.error,
      );
      return;
    }

    // Phone format is flexible — no +44 requirement

    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Session expired. Please login again.',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    isProfileSaving.value = true;
    try {
      String? updatedLogoUrl = await uploadLogo(tenantId);
      final finalLogoUrl = updatedLogoUrl ?? logoUrl.value;

      await _db.collection('tenants').doc(tenantId).update({
        'businessName': nameController.text.trim(),
        'phone': phoneController.text.trim(),
        'address': addressController.text.trim(),
        'logoUrl': finalLogoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      logoUrl.value = finalLogoUrl;
      businessName.value = nameController.text.trim();
      businessPhone.value = phoneController.text.trim();
      address.value = addressController.text.trim();
      selectedImage.value = null;

      Get.back();

      AppSnackbar().show(
        title: "Success",
        message: "Profile updated successfully",
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint("Error updating profile: $e");
      AppSnackbar().show(
        title: "Error",
        message: "Failed to update profile: $e",
        type: SnackType.error,
      );
    } finally {
      isProfileSaving.value = false;
    }
  }

  Future<void> updateQuoteValidity() async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      AppSnackbar().show(
        title: "Error",
        message: "Session expired. Please login again.",
        type: SnackType.error,
      );
      return;
    }

    int? days = int.tryParse(quoteValidityController.text);
    if (days == null || days < 1 || days > 365) {
      AppSnackbar().show(
        title: "Error",
        message: "Please enter a valid number of days (1-365)",
        type: SnackType.error,
      );
      return;
    }

    isLoading.value = true;
    try {
      await _db.collection('tenants').doc(tenantId).update({
        'quoteValidityDays': days,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      Navigator.of(Get.context!).pop();
      quoteValidityDays.value = days;
      AppSnackbar().show(
        title: "Success",
        message: "Quote validity updated successfully",
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to update quote validity: $e",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateCommunicationPreferences() async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Session expired. Please login again.',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    isLoading.value = true;
    try {
      await _db.collection('tenants').doc(tenantId).update({
        'communicationPreferences.quote.email': quoteEmail.value,
        'communicationPreferences.quote.sms': quoteSms.value,
        'communicationPreferences.invoice.email': invoiceEmail.value,
        'communicationPreferences.invoice.sms': invoiceSms.value,
        'communicationPreferences.reminder.email': reminderEmail.value,
        'communicationPreferences.reminder.sms': reminderSms.value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      AppSnackbar().show(
        title: "Success",
        message: "Communication preferences updated",
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to update preferences: $e",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  List<int> _normalizeReminderDays(
    dynamic value, {
    required List<int> defaultDays,
  }) {
    final days = <int>{};

    void addIfValid(dynamic raw) {
      final day = int.tryParse(raw.toString());
      if (day != null && day >= 1 && day <= 90) {
        days.add(day);
      }
    }

    if (value is List) {
      for (final item in value) {
        addIfValid(item);
      }
    } else if (value != null) {
      addIfValid(value);
    }

    final sorted = days.toList()..sort();
    return sorted.isEmpty ? List<int>.from(defaultDays) : sorted;
  }

  bool _isValidReminderDays(List<int> days) {
    return days.isNotEmpty && days.every((day) => day >= 1 && day <= 90);
  }

  bool _validateReminderSection({
    required bool enabled,
    required List<int> days,
    required bool email,
    required bool sms,
    required String label,
  }) {
    if (!enabled) return true;

    if (!_isValidReminderDays(days)) {
      AppSnackbar().show(
        title: "Error",
        message: "Enter a whole number between 1 and 90",
        type: SnackType.error,
      );
      return false;
    }

    if (!email && !sms) {
      AppSnackbar().show(
        title: "Error",
        message: "Enable Email or SMS for $label reminders.",
        type: SnackType.error,
      );
      return false;
    }

    return true;
  }

  void toggleReminderDay(RxList<int> days, int day) {
    if (days.contains(day)) {
      days.remove(day);
    } else {
      days.add(day);
    }
    days.sort();
  }

  void removeReminderDay(RxList<int> days, int day) {
    days.remove(day);
  }

  void addCustomReminderDay({
    required RxList<int> days,
    required TextEditingController textController,
  }) {
    final raw = textController.text.trim();
    final parsed = int.tryParse(raw);

    if (raw.isEmpty ||
        parsed == null ||
        parsed.toString() != raw ||
        parsed < 1 ||
        parsed > 90) {
      AppSnackbar().show(
        title: "Error",
        message: "Enter a whole number between 1 and 90",
        type: SnackType.error,
      );
      return;
    }

    if (!days.contains(parsed)) {
      days.add(parsed);
      days.sort();
    }
    textController.clear();
  }

  Future<void> updateReminderSettings() async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Session expired. Please login again.',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    if (!_validateReminderSection(
          enabled: quoteRemindersEnabled.value,
          days: quoteReminderDays.toList(),
          email: quoteReminderEmail.value,
          sms: quoteReminderSms.value,
          label: "quote",
        ) ||
        !_validateReminderSection(
          enabled: invoiceRemindersEnabled.value,
          days: invoiceReminderDays.toList(),
          email: invoiceReminderEmail.value,
          sms: invoiceReminderSms.value,
          label: "invoice",
        )) {
      return;
    }

    isLoading.value = true;
    try {
      await _db.collection('tenants').doc(tenantId).update({
        'reminderSettings': {
          'quote': {
            'enabled': quoteRemindersEnabled.value,
            'days': quoteReminderDays.toList()..sort(),
            'email': quoteReminderEmail.value,
            'sms': quoteReminderSms.value,
          },
          'invoice': {
            'enabled': invoiceRemindersEnabled.value,
            'days': invoiceReminderDays.toList()..sort(),
            'email': invoiceReminderEmail.value,
            'sms': invoiceReminderSms.value,
          },
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });
      AppSnackbar().show(
        title: "Success",
        message: "Reminder settings updated",
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to update reminder settings: $e",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateAutomationSettings() async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Session expired. Please login again.',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    isLoading.value = true;
    try {
      await _db.collection('tenants').doc(tenantId).update({
        'automationSettings.sendInvoiceOnComplete': sendInvoiceOnComplete.value,
        'automationSettings.bookingConfirmation.enabled':
            bookingConfirmationEnabled.value,
        'automationSettings.bookingConfirmation.email':
            bookingConfirmationEmail.value,
        'automationSettings.bookingConfirmation.sms':
            bookingConfirmationSms.value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      AppSnackbar().show(
        title: "Success",
        message: "Automation settings updated",
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to update automation settings: $e",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateJobReminderSettings() async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Session expired. Please login again.',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    isLoading.value = true;
    try {
      await _db.collection('tenants').doc(tenantId).update({
        'jobReminderSettings': {
          'enabled': jobRemindersEnabled.value,
          'notifyEmail': jobReminderEmail.value,
          'notifySMS': jobReminderSms.value,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });
      AppSnackbar().show(
        title: "Success",
        message: "24hr reminder settings saved",
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to save reminder settings: $e",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateNotificationPreferences() async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Session expired. Please login again.',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    isLoading.value = true;
    try {
      final prefData = {
        'quoteOpened': notifyQuoteOpened.value,
        'invoiceOpened': notifyInvoiceOpened.value,
        'jobStatusChanged': notifyJobStatus.value,
        'quoteAcceptedDeclined': notifyQuoteAccepted.value,
        'paymentStatusChanged': notifyPaymentStatusChanged.value,
        'jobOverdue': notifyJobOverdue.value,
      };

      AppPreferences.setShowOverdueNotifications(notifyJobOverdue.value);
      if (Get.isRegistered<daydone.NotificationController>()) {
        Get.find<daydone.NotificationController>().showOverdue.value =
            notifyJobOverdue.value;
      }

      await _db.collection('tenants').doc(tenantId).update({
        'notificationPreferences': prefData,
        'notifications': prefData, // Sync with possible web field
        'updatedAt': FieldValue.serverTimestamp(),
      });
      AppSnackbar().show(
        title: 'Success',
        message: 'Notification preferences updated',
        position: SnackPosition.BOTTOM,
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update notification preferences: $e',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateBankDetails() async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    isLoading.value = true;
    try {
      String accountNumberText = accountNumberController.text.trim();
      String sortCodeText = sortCodeController.text.trim();

      if (accountNumberText.length < 8) {
        AppSnackbar().show(
          title: "Error",
          message: "Account number must be at least 8 digits",
          type: SnackType.error,
        );
        isLoading.value = false;
        return;
      }

      if (sortCodeText.replaceAll('-', '').length < 6) {
        AppSnackbar().show(
          title: "Error",
          message: "Sort code must be 6 digits",
          type: SnackType.error,
        );
        isLoading.value = false;
        return;
      }

      await _db.collection('tenants').doc(tenantId).update({
        'bankDetails': {
          'accountName': accountNameController.text.trim(),
          'bankName': bankNameController.text.trim(),
          'accountNumber': accountNumberController.text.trim(),
          'sortCode': sortCodeController.text.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        // Root fields for legacy support
        'accountName': accountNameController.text.trim(),
        'bankName': bankNameController.text.trim(),
        'accountNumber': accountNumberController.text.trim(),
        'sortCode': sortCodeController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      accountName.value = accountNameController.text.trim();
      bankName.value = bankNameController.text.trim();
      accountNumber.value = accountNumberController.text.trim();
      sortCode.value = sortCodeController.text.trim();
      AppSnackbar().show(
        title: "Success",
        message: "Bank details updated",
        type: SnackType.success,
      );

      if (Get.context != null) {
        Navigator.of(Get.context!).pop();
      }
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to update bank details: $e",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateVatSettings(bool isRegistered) async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    isLoading.value = true;
    try {
      if (isRegistered) {
        String vat = vatNumberController.text.trim().toUpperCase();
        if (!vat.startsWith("GB")) {
          AppSnackbar().show(
            title: "Validation Error",
            message: "VAT number must start with GB",
            type: SnackType.error,
          );
          isLoading.value = false;
          return;
        }

        String digits = vat.substring(2).replaceAll(RegExp(r'\D'), '');
        if (digits.length != 9 && digits.length != 12) {
          AppSnackbar().show(
            title: "Validation Error",
            message: "VAT number must contain 9 or 12 digits (excluding GB)",
            type: SnackType.error,
          );
          isLoading.value = false;
          return;
        }
        // Update controller text with clean uppercase version
        vatNumberController.text = "GB$digits";
      }

      double vatRate = double.tryParse(defaultVatRateController.text) ?? 0.0;
      await _db.collection('tenants').doc(tenantId).update({
        'isVatRegistered': isRegistered,
        'vatNumber': vatNumberController.text.trim(),
        'defaultVatRate': vatRate,
        'pricesIncludeVat': pricesIncludeVat.value,
        'vatSettings': {
          'enabled': isRegistered, // Essential for Job Controllers
          'isVatRegistered': isRegistered,
          'vatNumber': vatNumberController.text.trim(),
          'defaultRate': vatRate, // Essential for Job Controllers
          'defaultVatRate': vatRate,
          'pricesIncludeVAT':
              pricesIncludeVat.value, // Essential for Job Controllers
          'pricesIncludeVat': pricesIncludeVat.value,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });
      isVatRegistered.value = isRegistered;
      vatNumber.value = vatNumberController.text.trim();
      defaultVatRate.value = vatRate;
      AppSnackbar().show(
        title: "Success",
        message: "VAT settings updated",
        type: SnackType.success,
      );
      if (Get.context != null) {
        Navigator.of(Get.context!).pop();
      }
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to update VAT settings: $e",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> connectStripe() async {
    isPaymentLoading.value = true;
    try {
      HttpsCallable callable = FirebaseFunctions.instance.httpsCallable(
        'createStripeConnectAccount',
      );

      final result = await callable.call({
        'tenantId': AppPreferences.getTenantId(),
        'email': AppPreferences.getEmail(),
        "platform": "app",
      });

      if (result.data != null && result.data['url'] != null) {
        final String url = result.data['url'];

        if (Platform.isIOS) {
          // On iOS: Use flutter_web_auth_2 (ASWebAuthenticationSession) for native Apple Passkeys & Face ID
          // Setting preferEphemeral to false allows access to the system's passkeys and cookies.
          // try {
          //   final authResult = await FlutterWebAuth2.authenticate(
          //     url: url,
          //     callbackUrlScheme: "daydone",
          //     options: const FlutterWebAuth2Options(preferEphemeral: false),
          //   );

          //   final uri = Uri.parse(authResult);
          //   _processStripeParams(uri.queryParameters);
          // } catch (authError) {
          //   log("Stripe WebAuth Session error/cancelled: $authError");
          // }
          // await fetchTenantData();

          final uri = Uri.parse(url);

          final launched = await launchUrl(
            uri,
            mode: LaunchMode.externalApplication, // Opens Safari
          );

          if (!launched) {
            log("Could not launch Stripe URL");
          }

          await fetchTenantData();
        } else {
          // On Android: Open the custom in-app StripeWebViewScreen as requested
          final resultUri = await Get.to(() => StripeWebViewScreen(url: url));

          if (resultUri != null && resultUri is Uri) {
            _processStripeParams(resultUri.queryParameters);
          } else {
            await fetchTenantData();
          }
        }
      } else {
        await fetchTenantData();
      }
    } catch (e) {
      log("Stripe Connection Error: $e");
      AppSnackbar().show(
        title: "Connection Error",
        message: "Failed to initiate Stripe connection: $e",
        type: SnackType.error,
      );
    } finally {
      isPaymentLoading.value = false;
    }
  }

  Future<void> completeStripeSetup() async {
    // For pending accounts, we re-run the onboarding link creation
    await connectStripe();
  }

  var isRefreshingBankDetails = false.obs;
  var isRefreshingPayout = false.obs;

  Future<void> checkStripeStatus() async {
    if (stripeAccountId.value.isEmpty) {
      AppSnackbar().show(
        title: "Info",
        message: "No Stripe account connected to check",
        type: SnackType.info,
      );
      return;
    }

    isRefreshingPayout.value = true;
    try {
      HttpsCallable callable = FirebaseFunctions.instance.httpsCallable(
        'getStripeAccountStatus',
      );
      await callable.call({
        'accountId': stripeAccountId.value,
        'tenantId': AppPreferences.getTenantId(),
      });
      await fetchTenantData(forceServer: true);
      AppSnackbar().show(
        title: "Success",
        message: "Stripe status refreshed",
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to check Stripe status: $e",
        type: SnackType.error,
      );
    } finally {
      isRefreshingPayout.value = false;
    }
  }

  Future<void> openStripeDashboard() async {
    if (stripeAccountId.value.isEmpty) {
      AppSnackbar().show(
        title: "Not Connected",
        message: "Please connect your Stripe account first.",
        type: SnackType.info,
      );
      return;
    }

    // Check if onboarding is completed
    if (stripeStatus.value != "active") {
      AppSnackbar().show(
        title: "Onboarding Pending",
        message:
            "Please complete your Stripe onboarding process first to access the dashboard.",
        type: SnackType.warning,
      );
      return;
    }

    isLoading.value = true;
    try {
      HttpsCallable callable = FirebaseFunctions.instance.httpsCallable(
        'createStripeDashboardLink',
      );

      final result = await callable.call({
        'tenantId': AppPreferences.getTenantId(),
      });

      if (result.data != null && result.data['url'] != null) {
        final Uri url = Uri.parse(result.data['url']);
        if (await canLaunchUrl(url)) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
        } else {
          throw 'Could not launch dashboard';
        }
      }
    } catch (e) {
      String errorMessage = e.toString();
      if (errorMessage.contains("onboarding")) {
        errorMessage =
            "Please complete your Stripe onboarding first. You may need to provide more information to Stripe.";
      }
      AppSnackbar().show(
        title: "Dashboard Error",
        message: errorMessage,
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void _showConfirmationDialog({
    required String title,
    required String message,
    required String confirmText,
    required VoidCallback onConfirm,
    Color? confirmButtonColor,
  }) {
    if (Get.context == null) return;
    final theme = ThemeConfig(Get.context!);

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: theme.McardBackground,
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: (confirmButtonColor ?? Colors.red).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: confirmButtonColor ?? Colors.red,
                  size: 32,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                style: outfitBold(fontSize: 20, color: theme.MprimaryText),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Text(
                  message,
                  style: outfitRegular(
                    fontSize: 14,
                    color: theme.MsecondaryText,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Get.back(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: theme.MstrokeColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        "Cancel",
                        style: outfitMedium(
                          fontSize: 16,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Get.back(); // close dialog
                        onConfirm();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: confirmButtonColor ?? Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        confirmText,
                        style: outfitMedium(fontSize: 16, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> disconnectStripe() async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    _showConfirmationDialog(
      title: "Disconnect Stripe",
      message:
          "Are you sure you want to disconnect your Stripe account?\n\nYou will no longer be able to send payment links or accept card payments.",
      confirmText: "Disconnect",
      onConfirm: () async {
        await Future.delayed(const Duration(milliseconds: 120));
        isPaymentLoading.value = true;
        DeletingProgressDialog.show(
          title: "Disconnecting Stripe",
          message:
              "Please wait, disconnecting your Stripe account. This may take a few moments...",
          icon: Icons.link_off_rounded,
        );

        String? errorMessage;
        bool success = false;
        try {
          HttpsCallable callable = FirebaseFunctions.instance.httpsCallable(
            'disconnectStripe',
          );
          final result = await callable.call({'tenantId': tenantId});
          if (result.data['success'] == true) {
            success = true;
            await fetchTenantData();
          } else {
            errorMessage =
                result.data['message']?.toString() ??
                "Failed to disconnect Stripe";
          }
        } on FirebaseFunctionsException catch (e) {
          errorMessage = e.message ?? "Failed to disconnect Stripe";
        } catch (e) {
          errorMessage = "Failed to disconnect Stripe: $e";
        } finally {
          isPaymentLoading.value = false;
          DeletingProgressDialog.hide();
        }

        if (success) {
          AppSnackbar().show(
            title: "Success",
            message: "Stripe account disconnected",
            type: SnackType.success,
          );
        } else if (errorMessage != null) {
          AppSnackbar().show(
            title: "Error",
            message: errorMessage,
            type: SnackType.error,
          );
        }
      },
    );
  }

  // --- MAILERLITE INTEGRATION ---
  Future<void> connectMailerLite() async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    isLoading.value = true;

    try {
      // Logic to initiate MailerLite connection (e.g. open auth URL or bottom sheet)
      AppSnackbar().show(
        title: "Integration",
        message: "MailerLite connection logic will be initiated.",
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to connect MailerLite: $e",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> disconnectMailerLite() async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    _showConfirmationDialog(
      title: "Disconnect MailerLite",
      message: "Are you sure you want to disconnect MailerLite?",
      confirmText: "Disconnect",
      onConfirm: () async {
        await Future.delayed(const Duration(milliseconds: 120));
        isLoading.value = true;
        DeletingProgressDialog.show(
          title: "Disconnecting MailerLite",
          message: "Please wait, disconnecting MailerLite...",
          icon: Icons.link_off_rounded,
        );

        String? errorMessage;
        bool success = false;
        try {
          await _db.collection('tenants').doc(tenantId).update({
            'mailerLiteSettings.connected': false,
            'updatedAt': FieldValue.serverTimestamp(),
          });
          isMailerLiteConnected.value = false;
          success = true;
        } catch (e) {
          errorMessage = "Failed to disconnect MailerLite: $e";
        } finally {
          isLoading.value = false;
          DeletingProgressDialog.hide();
        }

        if (success) {
          AppSnackbar().show(
            title: "Success",
            message: "MailerLite disconnected",
            type: SnackType.success,
          );
        } else if (errorMessage != null) {
          AppSnackbar().show(
            title: "Error",
            message: errorMessage,
            type: SnackType.error,
          );
        }
      },
    );
  }

  // --- ACCOUNTING INTEGRATION ---
  Future<void> connectAccounting(String provider) async {
    String? tenantId = AppPreferences.getTenantId();
    String? userEmail = AppPreferences.getEmail();
    if (tenantId == null || tenantId.isEmpty) return;

    // Show full-screen loader for better UX as requested
    Get.dialog(
      const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [CircularProgressIndicator(color: primary)],
        ),
      ),
      barrierDismissible: false,
    );

    isAccountingLoading.value = true;
    connectingProvider.value = provider;
    try {
      log(
        "Identifying user $userEmail for $provider connection (Tenant: $tenantId)",
      );

      String functionName = provider == 'quickbooks'
          ? 'initiateQuickBooksAuth'
          : 'initiateXeroAuth';
      HttpsCallable callable = FirebaseFunctions.instance.httpsCallable(
        functionName,
      );

      final isXero = provider == 'xero';
      // The Firebase project the call above goes to.
      final returnUrl = isXero
          ? xeroReturnUrl(Firebase.app().options.projectId)
          : null;

      final result = await callable.call({
        'tenantId': tenantId,
        'email': userEmail,
        'businessName': businessName.value.isEmpty
            ? 'My Business'
            : businessName.value,
        if (returnUrl != null) 'frontendUrl': returnUrl,
      });

      if (result.data['success'] == true && result.data['authUrl'] != null) {
        String authUrl = result.data['authUrl'];
        Uri uri = Uri.parse(authUrl);

        // Close the identify loader before opening browser
        if (Get.isDialogOpen ?? false) Get.back();

        if (await canLaunchUrl(uri)) {
          // An in-app browser does not hand the return link back to the app.
          await launchUrl(
            uri,
            mode: isXero
                ? LaunchMode.externalApplication
                : LaunchMode.inAppBrowserView,
          );
          AppSnackbar().show(
            title: "Redirecting",
            message: "Opening browser for $provider authorization...",
            type: SnackType.success,
          );
        } else {
          AppSnackbar().show(
            title: "Redirecting",
            message: "Launch Browser manually to: $authUrl",
            type: SnackType.success,
          );
        }
      } else {
        if (Get.isDialogOpen ?? false) Get.back();
        throw Exception("Failed to get authorization URL");
      }
    } catch (e) {
      if (Get.isDialogOpen ?? false) Get.back();
      AppSnackbar().show(
        title: "Connection Error",
        message: "Failed to connect $provider: $e",
        type: SnackType.error,
      );
    } finally {
      isAccountingLoading.value = false;
      connectingProvider.value = "";
    }
  }

  Future<void> disconnectAccounting() async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    if (accountingProvider.value.isEmpty) return;

    String providerName = accountingProvider.value == 'quickbooks'
        ? 'QuickBooks'
        : 'Xero';

    _showConfirmationDialog(
      title: "Disconnect $providerName",
      message:
          "Are you sure you want to disconnect $providerName? You will need to reconnect.",
      confirmText: "Disconnect",
      onConfirm: () async {
        await Future.delayed(const Duration(milliseconds: 120));
        isAccountingLoading.value = true;
        DeletingProgressDialog.show(
          title: "Disconnecting $providerName",
          message:
              "Please wait, disconnecting $providerName. This may take a few moments...",
          icon: Icons.link_off_rounded,
        );

        String? errorMessage;
        bool success = false;
        try {
          String functionName = accountingProvider.value == 'quickbooks'
              ? 'disconnectQuickBooks'
              : 'disconnectXero';
          HttpsCallable callable = FirebaseFunctions.instance.httpsCallable(
            functionName,
          );
          await callable.call({'tenantId': tenantId});
          success = true;
          await fetchTenantData();
        } catch (e) {
          errorMessage = "Failed to disconnect: $e";
        } finally {
          isAccountingLoading.value = false;
          DeletingProgressDialog.hide();
        }

        if (success) {
          AppSnackbar().show(
            title: "Success",
            message: "$providerName disconnected",
            type: SnackType.success,
          );
        } else if (errorMessage != null) {
          AppSnackbar().show(
            title: "Error",
            message: errorMessage,
            type: SnackType.error,
          );
        }
      },
    );
  }

  /// Confirms the saved payment account still exists in Xero, and shows its
  /// name if the tenant has none saved. Never writes to the tenant. Asks Xero
  /// at most every ten minutes.
  Future<void> checkXeroPaymentAccount() async {
    final savedCode = accountingPaymentAccountCode.value;
    final savedId = accountingPaymentAccountId.value;
    final tenantId = AppPreferences.getTenantId() ?? '';
    if (accountingProvider.value != 'xero' ||
        !isAccountingConnected.value ||
        tenantId.isEmpty ||
        (savedCode.isEmpty && savedId.isEmpty)) {
      xeroPaymentAccountWarning.value = '';
      _xeroAccountCheckKey = '';
      return;
    }

    final key = '$tenantId|$_xeroOrganisationId|$savedId|$savedCode';
    final checkedAt = _xeroAccountCheckedAt;
    if (_isCheckingXeroAccount ||
        (key == _xeroAccountCheckKey &&
            checkedAt != null &&
            DateTime.now().difference(checkedAt) <
                const Duration(minutes: 10))) {
      if (key == _xeroAccountCheckKey &&
          accountingPaymentAccountName.value.isEmpty) {
        accountingPaymentAccountName.value = _xeroCheckedAccountName;
      }
      return;
    }

    _isCheckingXeroAccount = true;
    _xeroAccountCheckKey = key;
    _xeroAccountCheckedAt = DateTime.now();
    _xeroCheckedAccountName = '';
    xeroPaymentAccountWarning.value = '';
    try {
      final res = await XeroService.getPaymentAccounts(tenantId);
      // The selection or connection changed while Xero was answering.
      if (_xeroAccountCheckKey != key) return;
      final matched = findXeroAccount(
        res.accounts,
        savedId: savedId,
        savedCode: savedCode,
      );
      if (matched == null) {
        xeroPaymentAccountWarning.value =
            'Payment account "${savedCode.isNotEmpty ? savedCode : savedId}" '
            'was not found in Xero. Choose another account.';
      } else {
        _xeroCheckedAccountName = matched.name;
        if (accountingPaymentAccountName.value.isEmpty) {
          accountingPaymentAccountName.value = matched.name;
        }
      }
    } catch (e) {
      log('Xero payment account check failed: $e');
      if (_xeroAccountCheckKey == key) {
        xeroPaymentAccountWarning.value =
            'Could not check the Xero payment account. Tap to try again.';
        // A failed check is not remembered, so the next one asks Xero again.
        _xeroAccountCheckedAt = null;
      }
    } finally {
      _isCheckingXeroAccount = false;
    }
  }

  Future<void> saveXeroAccountCodes({
    required String paymentAccountCode,
    required String expenseAccountCode,
    String? paymentAccountId,
    String? paymentAccountName,
  }) async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    final Map<String, dynamic> updateData = {
      'accountingIntegration.settings.paymentAccountCode': paymentAccountCode,
      'accountingIntegration.paymentFees.expenseAccountCode': expenseAccountCode,
    };
    if (paymentAccountId != null) {
      updateData['accountingIntegration.settings.paymentAccountId'] = paymentAccountId;
    }
    if (paymentAccountName != null) {
      updateData['accountingIntegration.settings.paymentAccountName'] = paymentAccountName;
    }

    await _db.collection('tenants').doc(tenantId).update(updateData);
    // The account was just picked from Xero's own list.
    xeroPaymentAccountWarning.value = '';
    _xeroAccountCheckKey = '';
    accountingPaymentAccountCode.value = paymentAccountCode;
    if (paymentAccountId != null) {
      accountingPaymentAccountId.value = paymentAccountId;
    }
    if (paymentAccountName != null) {
      accountingPaymentAccountName.value = paymentAccountName;
    }
    accountingExpenseAccountCode.value = expenseAccountCode;
  }

  /// Returns false when the settings could not be saved.
  Future<bool> updateAccountingSettings({
    required bool autoSync,
    required bool syncInvoicesOnly,
    required bool syncCustomers,
    required bool syncProducts,
    required bool syncPayments,
    required String invoicePrefix,
    required String quotePrefix,
    required bool paymentFeesEnabled,
    double paymentPercentageFee = 0.0,
    double paymentFixedFee = 0.0,
    String? expenseAccountCode,
  }) async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return false;

    isLoading.value = true;
    try {
      final effectiveExpenseCode = expenseAccountCode ?? accountingExpenseAccountCode.value;
      await _db.collection('tenants').doc(tenantId).update({
        'accountingIntegration.autoSync': autoSync,
        'accountingIntegration.syncInvoicesOnly': syncInvoicesOnly,
        'accountingIntegration.settings.syncCustomers': syncCustomers,
        'accountingIntegration.settings.syncProducts': syncProducts,
        'accountingIntegration.settings.syncPayments': syncPayments,
        'accountingIntegration.settings.invoicePrefix': invoicePrefix,
        'accountingIntegration.settings.quotePrefix': quotePrefix,
        // Top-level paymentFees path used by backend
        'accountingIntegration.paymentFees.enabled': paymentFeesEnabled,
        if (effectiveExpenseCode.isNotEmpty)
          'accountingIntegration.paymentFees.expenseAccountCode': effectiveExpenseCode,
      });

      // Re-queue fee sync if Xero
      if (accountingProvider.value == 'xero') {
        XeroService.retryFeeSync(tenantId);
      }
      // The listener will automatically update the UI observables.
      return true;
    } catch (e) {
      log("Error updating accounting settings: $e");
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  // --- SUBSCRIPTION MANAGEMENT ---
  Future<void> manageSubscription() async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    if (paymentMethod.isEmpty) {
      Get.dialog(
        Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: Get.isDarkMode
              ? const Color(0xFF1E1E1E)
              : Colors.white,
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF9333EA).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.credit_card_rounded,
                    color: Color(0xFF9333EA),
                    size: 32,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  "Payment Provider",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Get.isDarkMode
                        ? Colors.white
                        : const Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  "Please choose a payment provider to manage your subscription.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Get.isDarkMode
                        ? Colors.white70
                        : const Color(0xFF6B7280),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      Get.back();
                      paymentMethod.value = 'stripe';

                      try {
                        if (tenantId.isNotEmpty) {
                          await FirebaseFirestore.instance
                              .collection('tenants')
                              .doc(tenantId)
                              .update({'paymentMethod': 'stripe'});
                        }
                      } catch (e) {
                        debugPrint(
                          'Error saving payment method to Firebase: \$e',
                        );
                      }

                      manageSubscription();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF9333EA),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      "Manage with Stripe",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Get.back(),
                    style: TextButton.styleFrom(
                      foregroundColor: Get.isDarkMode
                          ? Colors.white70
                          : const Color(0xFF6B7280),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      "Cancel",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }

    isPaymentLoading.value = true;

    final returnUrl = '${ApiConfig.webUrl}subscription';

    try {
      await launchUrl(
        Uri.parse(returnUrl),
        mode: LaunchMode.externalApplication,
      );
      // String endpoint = '';
      // if (paymentMethod.value == 'stripe') {
      //   endpoint = 'createStripeBillingPortal';
      // } else if (paymentMethod.value == 'gocardless') {
      //   endpoint = 'createGoCardlessBillingPortal';
      // } else {
      //   throw Exception("Unsupported payment method: ${paymentMethod.value}");
      // }

      // final returnUrl = '${ApiConfig.webUrl}subscription';

      // String? token;
      // try {
      //   token = await FirebaseAuth.instance.currentUser?.getIdToken();
      // } catch (e) {
      //   debugPrint("Error getting auth token: $e");
      // }

      // final url = Uri.parse('${ApiConfig.baseUrl}/$endpoint');
      // final response = await http.post(
      //   url,
      //   headers: {
      //     'Content-Type': 'application/json',
      //     if (token != null) 'Authorization': 'Bearer $token',
      //   },
      //   body: jsonEncode({
      //     'data': {'tenantId': tenantId, 'returnUrl': returnUrl},
      //   }),
      // );

      // dynamic responseBody;
      // try {
      //   responseBody = jsonDecode(response.body);
      // } catch (_) {
      //   // If it's not JSON, we'll handle it below
      // }

      // // If the cloud function throws an HttpsError, it often returns { "error": { "message": "..." } }
      // if (responseBody != null && responseBody['error'] != null) {
      //   final errorMsg = responseBody['error']['message'] ?? 'Unknown error';
      //   throw Exception(errorMsg);
      // }

      // if (response.statusCode != 200) {
      //   throw Exception(
      //     "Failed to contact billing service: ${response.statusCode}",
      //   );
      // }

      // final responseData =
      //     responseBody['result'] ?? responseBody['data'] ?? responseBody;

      // if (responseData != null && responseData['url'] != null) {
      //   final Uri billingUrl = Uri.parse(responseData['url']);
      //   if (await canLaunchUrl(billingUrl)) {
      //     await launchUrl(billingUrl, mode: LaunchMode.externalApplication);
      //   } else {
      //     throw Exception('Could not open billing portal.');
      //   }
      // } else {
      //   throw Exception('Could not open billing portal.');
      // }
    } catch (e) {
      // debugPrint('Error opening billing portal: $e');
      // String errorMessage = 'Failed to open billing portal. Please try again.';
      // if (e is Exception) {
      //   errorMessage = e.toString().replaceAll('Exception: ', '');
      // }
      // AppSnackbar().show(
      //   title: "Error",
      //   message: errorMessage,
      //   type: SnackType.error,
      // );
    } finally {
      isPaymentLoading.value = false;
    }
  }

  Future<void> cancelGoCardlessSubscription() async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    _showConfirmationDialog(
      title: "Cancel Subscription",
      message:
          "Are you sure you want to cancel your subscription?\n\nYou will retain access until the end of your billing period.",
      confirmText: "Cancel Plan",
      onConfirm: () async {
        isPaymentLoading.value = true;
        try {
          HttpsCallable callable = FirebaseFunctions.instance.httpsCallable(
            'cancelGoCardlessSubscription',
          );
          final result = await callable.call({'tenantId': tenantId});

          if (result.data['success'] == true) {
            AppSnackbar().show(
              title: "Success",
              message: "Subscription cancelled successfully",
              type: SnackType.success,
            );
            await fetchTenantData();
          } else {
            throw Exception("Failed to cancel subscription");
          }
        } catch (e) {
          AppSnackbar().show(
            title: "Error",
            message: "Failed to cancel subscription: $e",
            type: SnackType.error,
          );
        } finally {
          isPaymentLoading.value = false;
        }
      },
    );
  }

  // --- CERTIFICATE SETTINGS METHODS ---
  Future<void> fetchCertificateSettings() async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    try {
      DocumentSnapshot doc = await _db
          .collection('certificate_settings')
          .doc(tenantId)
          .get();
      if (doc.exists) {
        var data = doc.data() as Map<String, dynamic>;

        certBusinessCode.value = data['businessCode'] ?? 'DD';
        certBusinessCodeController.text = certBusinessCode.value;

        certGasSafeNumber.value = data['gasSafeNumber'] ?? '';
        certGasSafeNumberController.text = certGasSafeNumber.value;

        if (data['engineers'] != null) {
          certEngineers.value = List<Map<String, dynamic>>.from(
            data['engineers'],
          );
        }

        if (data['applianceTypes'] != null) {
          certApplianceTypes.value = List<Map<String, dynamic>>.from(
            data['applianceTypes'],
          );
        }

        if (data['emailSettings'] != null) {
          Map<String, dynamic> emailSet = Map<String, dynamic>.from(
            data['emailSettings'],
          );
          certEmailAutoSendOnCompletion.value =
              emailSet['autoSendOnCompletion'] ?? true;
          certEmailCcOwner.value = emailSet['ccOwner'] ?? true;

          certEmailSubject.value =
              emailSet['subject'] ??
              'Your {certificateType} Certificate - {certificateNumber}';
          certEmailSubjectController.text = certEmailSubject.value;

          certEmailBody.value =
              emailSet['body'] ??
              "Dear {customerName},\n\nPlease find attached your {certificateType} certificate.\n\nCertificate Number: {certificateNumber}\nInspection Date: {inspectionDate}\nEngineer: {engineerName}\n\nIf you have any questions, please don't hesitate to contact us.\n\nBest regards,\n{companyName}";
          certEmailBodyController.text = certEmailBody.value;
        }
      }
    } catch (e) {
      debugPrint("Failed to fetch certificate settings: $e");
    }
  }

  Future<void> saveCertificateSettings() async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    // Sync back text field values to obs
    certBusinessCode.value = certBusinessCodeController.text.trim();
    certGasSafeNumber.value = certGasSafeNumberController.text.trim();
    certEmailSubject.value = certEmailSubjectController.text.trim();
    certEmailBody.value = certEmailBodyController.text.trim();

    if (certBusinessCode.value.isEmpty || certGasSafeNumber.value.isEmpty) {
      AppSnackbar().show(
        title: "Warning",
        message: "Business Code and Gas Safe Number are required.",
        type: SnackType.error,
      );
      return;
    }

    isLoading.value = true;
    try {
      await _db.collection('certificate_settings').doc(tenantId).set({
        'businessCode': certBusinessCode.value,
        'gasSafeNumber': certGasSafeNumber.value,
        'engineers': certEngineers.toList(),
        'applianceTypes': certApplianceTypes.toList(),
        'emailSettings': {
          'autoSendOnCompletion': certEmailAutoSendOnCompletion.value,
          'ccOwner': certEmailCcOwner.value,
          'subject': certEmailSubject.value,
          'body': certEmailBody.value,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      Get.back();

      AppSnackbar().show(
        title: "Success",
        message: "Settings saved successfully!",
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to save settings: $e",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void addEngineer() {
    String name = newEngineerNameController.text.trim();
    String regNumber = newEngineerRegNumberController.text.trim();
    String email = newEngineerEmailController.text.trim();

    if (name.isEmpty) {
      AppSnackbar().show(
        title: "Error",
        message: "Name is required.",
        type: SnackType.error,
      );
      return;
    }

    if (RegExp(r'^\s').hasMatch(newEngineerNameController.text)) {
      AppSnackbar().show(
        title: "Error",
        message: "Name cannot start with a blank space.",
        type: SnackType.error,
      );
      return;
    }

    if (RegExp(r'[0-9]').hasMatch(name)) {
      AppSnackbar().show(
        title: "Error",
        message: "Name cannot contain numbers.",
        type: SnackType.error,
      );
      return;
    }

    if (regNumber.isEmpty) {
      AppSnackbar().show(
        title: "Error",
        message: "Registration Number is required.",
        type: SnackType.error,
      );
      return;
    }

    if (email.isEmpty || !GetUtils.isEmail(email)) {
      AppSnackbar().show(
        title: "Error",
        message: "Please enter a valid email address.",
        type: SnackType.error,
      );
      return;
    }

    certEngineers.add({
      'id': DateTime.now().millisecondsSinceEpoch,
      'name': name,
      'regNumber': regNumber,
      'email': email,
    });
    newEngineerNameController.clear();
    newEngineerRegNumberController.clear();
    newEngineerEmailController.clear();
    showEngineerForm.value = false;
  }

  void removeEngineer(int id) {
    certEngineers.removeWhere((element) => element['id'] == id);
  }

  void addAppliance() {
    String type = newApplianceTypeController.text.trim();
    String category = newApplianceCategory.value;

    if (type.isEmpty) {
      AppSnackbar().show(
        title: "Error",
        message: "Appliance type is required.",
        type: SnackType.error,
      );
      return;
    }

    if (RegExp(r'^\s').hasMatch(newApplianceTypeController.text)) {
      AppSnackbar().show(
        title: "Error",
        message: "Appliance type cannot start with a blank space.",
        type: SnackType.error,
      );
      return;
    }

    if (RegExp(r'[0-9]').hasMatch(type)) {
      AppSnackbar().show(
        title: "Error",
        message: "Appliance type cannot contain numbers.",
        type: SnackType.error,
      );
      return;
    }

    certApplianceTypes.add({
      'id': DateTime.now().millisecondsSinceEpoch,
      'type': type,
      'category': category,
    });
    newApplianceTypeController.clear();
    newApplianceCategory.value = 'gas';
    showApplianceForm.value = false;
  }

  void removeAppliance(int id) {
    certApplianceTypes.removeWhere((element) => element['id'] == id);
  }
}
