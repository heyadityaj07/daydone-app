import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/firebase_options.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

// ─── Background handler (top-level, outside any class) ────────────────────────
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // 1. Initialize Firebase for the background process
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  debugPrint('[FCM] Background message: ${message.messageId}');

  // 2. If it has notification data, or if it's a data-only message that needs showing,
  // we manually trigger a local notification.
  if (message.notification != null || message.data.isNotEmpty) {
    await FCMService.instance.showLocalNotification(message);
  }
}

// ─── FCMService ────────────────────────────────────────────────────────────────
class FCMService with WidgetsBindingObserver {
  FCMService._();
  static final FCMService instance = FCMService._();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Local notifications plugin (used to show heads-up banners on Android)
  final FlutterLocalNotificationsPlugin _localNotif =
      FlutterLocalNotificationsPlugin();

  // High-importance Android channel for heads-up notifications
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'day_done_high_importance',
    'DayDone Notifications',
    description: 'Push notifications for DayDone app',
    importance: Importance.max,
    playSound: true,
  );

  // ─── Initialise ─────────────────────────────────────────────────────────────
  Future<void> initialize() async {
    // 0. Register Lifecycle Observer
    WidgetsBinding.instance.addObserver(this);

    // 1. Request permission (iOS / Android 13+)
    await _requestPermission();

    // 2. Set up local notifications plugin
    await _initLocalNotifications();

    // 3. Register the background handler
    // (Already called in main.dart, but safe to keep here for initialization)
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // 4. Foreground message handler – show a local notification
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // 5. Notification-tap handler when app is in background (not terminated)
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // 6. Handle notification tap when app was terminated
    final RemoteMessage? initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationTap(initialMessage);
    }

    // 7. Get & save token
    await refreshAndSaveToken();

    // 8. Refresh token whenever it rotates
    _fcm.onTokenRefresh.listen((newToken) async {
      debugPrint('[FCM] Token refreshed: $newToken');
      await _saveTokenToFirestore(newToken);
    });

    // 9. Reset badge count on startup
    await resetBadgeCount();
  }

  // ─── Reset Badge Count (iOS) ────────────────────────────────────────────────
  Future<void> resetBadgeCount() async {
    try {
      if (Platform.isIOS) {
        // Use custom MethodChannel to clear the badge.
        const channel = MethodChannel('com.daydoneapp.mobile/badge');
        await channel.invokeMethod('resetBadgeCount');
        debugPrint('[FCM] Badge count reset to 0 via custom MethodChannel');
      }
    } catch (e) {
      debugPrint('[FCM] Error resetting badge count: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint('[FCM] App resumed, resetting badge count');
      resetBadgeCount();
    }
  }

  // ─── Permission ─────────────────────────────────────────────────────────────
  Future<void> _requestPermission() async {
    final settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    debugPrint('[FCM] Permission: ${settings.authorizationStatus}');
  }

  // ─── Local notifications setup ───────────────────────────────────────────────
  Future<void> _initLocalNotifications() async {
    // Create the Android channel
    await _localNotif
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    const initSettingsAndroid = AndroidInitializationSettings(
      '@mipmap/launcher_icon',
    );
    const initSettingsIOS = DarwinInitializationSettings(
      requestAlertPermission: false, // already requested via FCM
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: initSettingsAndroid,
      iOS: initSettingsIOS,
    );

    await _localNotif.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onLocalNotifTap,
    );

    // Ensure foreground notifications show on iOS too
    await _fcm.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  // ─── Foreground message ──────────────────────────────────────────────────────
  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('[FCM] Foreground message: ${message.messageId}');
    showLocalNotification(message);

    // Show an in-app snackbar so the user can tap through to Notifications
    String title = message.notification?.title ?? 'New Notification';
    String body = message.notification?.body ?? '';

    // Fallback for data-only new_enquiry
    if (message.notification == null && message.data['type'] == 'new_enquiry') {
      title = 'New Enquiry';
      body = 'You have received a new enquiry.';
    }

    AppSnackbar().show(
      title: title,
      message: body,
      type: SnackType.info,
    );
  }

  // ─── Show a local heads-up notification ────────────────────────────────────
  Future<void> showLocalNotification(RemoteMessage message) async {
    String? title = message.notification?.title;
    String? body = message.notification?.body;

    if (message.notification == null) {
      if (message.data['type'] == 'new_enquiry') {
        title = 'New Enquiry';
        body = 'You have received a new enquiry.';
      } else {
        return; // Other data-only messages – handle silently
      }
    }

    final androidDetails = AndroidNotificationDetails(
      _channel.id,
      _channel.name,
      channelDescription: _channel.description,
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker',
      icon: '@mipmap/launcher_icon',
    );

    const iosDetails = DarwinNotificationDetails();

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotif.show(
      message.hashCode,
      title ?? 'Notification',
      body,
      details,
      payload: jsonEncode(message.data),
    );
  }

  // ─── Handle tap on local notification ───────────────────────────────────────
  void _onLocalNotifTap(NotificationResponse response) {
    if (response.payload == null) return;
    try {
      final data = jsonDecode(response.payload!) as Map<String, dynamic>;
      _navigateFromData(data);
    } catch (_) {}
  }

  // ─── Handle tap from FCM (background / terminated) ──────────────────────────
  void _handleNotificationTap(RemoteMessage message) {
    debugPrint('[FCM] Notification tapped: ${message.data}');
    _navigateFromData(message.data);
  }

  // ─── Navigation from notification data ──────────────────────────────────────
  void _navigateFromData(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    final jobId = data['jobId'] as String?;

    const jobTypes = [
      'job_assigned',
      'job_updated',
      'job_created',
      'job_completed',
      'job_started',
      'job_cancelled',
      'job_overdue',
      'job_paid',
      'task_completed',
      'task_overdue',
      'quotation_accepted',
      'quotation_rejected',
      'payment_received',
      'payment_verified',
      'payment_rejected',
      'payment_verification_required',
      'invoice_viewed',
      'job_allocated',
    ];

    if (jobTypes.contains(type) && jobId != null) {
      final role = AppPreferences.getRole();
      if (role == 'employee') {
        Get.toNamed(Routes.employeeJobDetail, arguments: jobId);
      } else {
        Get.toNamed(
          Routes.jobDetails,
          arguments: type == 'payment_verification_required'
              ? {'jobId': jobId, 'tab': 'Payment'}
              : jobId,
        );
      }
      return;
    }

    if (type == 'customer_added') {
      Get.toNamed(Routes.customers);
      return;
    }

    if (type == 'employee_joined') {
      Get.toNamed(Routes.customers);
      return;
    }

    if (type == 'new_enquiry') {
      Get.toNamed(Routes.enquire);
      return;
    }

    if (type == 'weekly_diary_reminder') {
      final role = AppPreferences.getRole();
      if (role == 'employee') {
        Get.toNamed(Routes.employeeJob);
      } else {
        Get.toNamed(Routes.jobs);
      }
      return;
    }

    if (type == 'holiday_request' ||
        type == 'holiday_request_pending' ||
        type == 'holiday_approved' ||
        type == 'holiday_rejected') {
      final role = AppPreferences.getRole();
      if (role == 'employee') {
        Get.toNamed(Routes.holiday);
      } else {
        Get.toNamed(Routes.holidaymanagement);
      }
      return;
    }

    if (type == null || type == 'general' || type.isEmpty) {
      final role = AppPreferences.getRole();
      if (role == 'employee') {
        Get.toNamed(Routes.employeeNotification);
      } else {
        Get.toNamed(Routes.notification);
      }
      return;
    }
  }

  // ─── Token management ────────────────────────────────────────────────────────
  Future<void> refreshAndSaveToken() async {
    try {
      String? token;
      if (Platform.isIOS) {
        // APNS token registration is asynchronous and may take a moment.
        // We retry up to 5 times with a 1-second delay.
        for (int i = 0; i < 5; i++) {
          final apnsToken = await _fcm.getAPNSToken();
          if (apnsToken != null) {
            debugPrint('[FCM] APNS Token received: $apnsToken');
            token = await _fcm.getToken();
            break;
          }
          debugPrint('[FCM] APNS Token not ready yet, retrying... ($i)');
          await Future.delayed(const Duration(seconds: 1));
        }

        if (token == null) {
          debugPrint(
            '[FCM] Failed to get APNS token after 5 retries. Token save skipped.',
          );
          return;
        }
      } else {
        token = await _fcm.getToken();
      }

      if (token == null) {
        debugPrint('[FCM] FCM Token is null, skipping save');
        return;
      }
      debugPrint('[FCM] Token: $token');
      await _saveTokenToFirestore(token);
    } catch (e) {
      debugPrint('[FCM] Error getting token: $e');
    }
  }

  Future<void> _saveTokenToFirestore(String token) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        debugPrint('[FCM] No authenticated user – token not saved');
        return;
      }

      await _db.collection('users').doc(user.uid).update({
        'fcmToken': token,
        'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
        'platform': Platform.operatingSystem,
      });

      debugPrint('[FCM] Token saved to Firestore for uid: ${user.uid}');
    } catch (e) {
      debugPrint('[FCM] Error saving token: $e');
    }
  }

  /// Call this on logout to remove the token so the user stops receiving
  /// push notifications on this device after signing out.
  Future<void> clearTokenOnLogout() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await _db.collection('users').doc(user.uid).update({
          'fcmToken': FieldValue.delete(),
          'fcmTokenUpdatedAt': FieldValue.delete(),
          'platform': FieldValue.delete(),
        });
      }
      await _fcm.deleteToken();
      await resetBadgeCount();
      debugPrint('[FCM] Token and badge cleared on logout');
    } catch (e) {
      debugPrint('[FCM] Error clearing token: $e');
    }
  }
}
