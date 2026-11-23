import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class ContactSupportController extends GetxController {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final messageController = TextEditingController();

  final isLoading = false.obs;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _supportEmail = 'support@daydone.co.uk';
  static const String _supportSubject = 'DayDone Support';

  Future<void> emailSupportDirectly() async {
    final message = messageController.text.trim();

    final emailUri = Uri(
      scheme: 'mailto',
      path: _supportEmail,
      queryParameters: <String, String>{
        'subject': _supportSubject,
        'body': message,
      },
    );

    final launched = await launchUrl(
      emailUri,
      mode: LaunchMode.platformDefault,
    );
    if (!launched) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Could not open your email app.',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    }
  }

  Future<void> submitContactForm() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final message = messageController.text.trim();

    if (name.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please enter your full name',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    if (email.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please enter your email address',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!emailRegex.hasMatch(email)) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please enter a valid email address',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    if (message.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please enter your message',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    isLoading.value = true;

    try {
      String ipAddress = 'Unknown';
      try {
        final response = await http.get(
          Uri.parse('https://api.ipify.org?format=json'),
        );
        if (response.statusCode == 200) {
          ipAddress = jsonDecode(response.body)['ip'];
        }
      } catch (e) {
        debugPrint('Failed to get IP address: $e');
      }

      String userAgent = 'Unknown Device';
      try {
        final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
        if (kIsWeb) {
          final webBrowserInfo = await deviceInfo.webBrowserInfo;
          userAgent = webBrowserInfo.userAgent ?? 'Web Browser';
        } else {
          switch (defaultTargetPlatform) {
            case TargetPlatform.android:
              final androidInfo = await deviceInfo.androidInfo;
              userAgent =
                  'Android ${androidInfo.version.release} (API ${androidInfo.version.sdkInt}) - ${androidInfo.brand} ${androidInfo.model}';
              break;
            case TargetPlatform.iOS:
              final iosInfo = await deviceInfo.iosInfo;
              userAgent =
                  'iOS ${iosInfo.systemVersion} - ${iosInfo.name} ${iosInfo.model}';
              break;
            case TargetPlatform.linux:
            case TargetPlatform.macOS:
            case TargetPlatform.windows:
            case TargetPlatform.fuchsia:
              userAgent = defaultTargetPlatform.name;
              break;
          }
        }
      } catch (e) {
        debugPrint('Failed to get device info: $e');
      }

      final docRef = _firestore.collection('contactFormSubmissions').doc();

      await docRef.set({
        'email': email,
        'ipAddress': ipAddress,
        'message': message,
        'messageId': docRef.id,
        'name': name,
        'sentAt': FieldValue.serverTimestamp(),
        'status': 'sent',
        'submittedAt': FieldValue.serverTimestamp(),
        'userAgent': userAgent,
      });

      AppSnackbar().show(
        title: 'Success',
        message: 'Message sent successfully',
        position: SnackPosition.BOTTOM,
        type: SnackType.success,
      );

      nameController.clear();
      emailController.clear();
      messageController.clear();
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to send message: $e',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    messageController.dispose();
    super.onClose();
  }
}
