import 'dart:io' show Platform;

import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// A calendar app subscribes with `webcal://`, which means "this is a calendar
/// feed, keep it up to date". Everything else about the address is unchanged.
String calendarFeedWebcalUrl(String httpsUrl) =>
    httpsUrl.replaceFirst(RegExp(r'^https?://'), 'webcal://');

/// Link a phone calendar to DayDone. The feed is read-only: the phone can show
/// jobs but cannot change them, so every change is still made in this app.
class CalendarSyncController extends GetxController {
  final RxBool isLoading = true.obs;
  final RxBool isBusy = false.obs;

  /// The feed address, or null when this account has no link yet. It lives on
  /// the server, so the web, this app and a new phone all show the same link.
  final RxnString feedUrl = RxnString();

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  /// webcal:// links work in the iPhone calendar. Android has no standard
  /// handler, so people add the address in Google Calendar instead.
  bool get supportsOneTapSubscribe => !kIsWeb && Platform.isIOS;

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  Future<void> _load() async {
    try {
      if (_uid != null) {
        // create: false only looks, so opening the screen never makes a link.
        final result = await FirebaseFunctions.instance
            .httpsCallable('getCalendarFeedLink')
            .call({'create': false});
        feedUrl.value = _urlFrom(result.data);
      }
    } catch (e) {
      debugPrint('CalendarSync: could not load the link: $e');
    } finally {
      isLoading.value = false;
    }
  }

  static String? _urlFrom(dynamic data) {
    final url = data is Map ? data['url'] : null;
    return url is String && url.startsWith('https://') ? url : null;
  }

  Future<void> _fetch(String callable, [Map<String, dynamic>? args]) async {
    if (isBusy.value || _uid == null) return;
    isBusy.value = true;
    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable(callable)
          .call(args);
      final url = _urlFrom(result.data);
      if (url == null) throw StateError('Unexpected response');
      feedUrl.value = url;
    } catch (e) {
      debugPrint('CalendarSync: $callable failed: $e');
      _error('Could not update the link. Check your connection and try again.');
    } finally {
      isBusy.value = false;
    }
  }

  /// First link for this account.
  Future<void> createLink() => _fetch('getCalendarFeedLink');

  /// Replace the link. The old one stops working.
  Future<void> resetLink() => _fetch('resetCalendarFeedLink');

  /// Turn the link off. Phone calendars stop updating from it.
  Future<void> turnOff() async {
    if (isBusy.value || _uid == null) return;
    isBusy.value = true;
    try {
      await FirebaseFunctions.instance
          .httpsCallable('revokeCalendarFeedLink')
          .call();
      feedUrl.value = null;
      AppSnackbar().show(
        title: 'Calendar link turned off',
        message: 'Your phone calendar will stop updating.',
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint('CalendarSync: revoke failed: $e');
      _error('Could not turn the link off. Check your connection and try again.');
    } finally {
      isBusy.value = false;
    }
  }

  Future<void> copyLink() async {
    final url = feedUrl.value;
    if (url == null) return;
    await Clipboard.setData(ClipboardData(text: url));
    AppSnackbar().show(
      title: 'Link copied',
      message: 'Paste it into your calendar app.',
      type: SnackType.success,
    );
  }

  Future<void> shareLink() async {
    final url = feedUrl.value;
    if (url == null) return;
    await Share.share(url, subject: 'DayDone calendar');
  }

  /// iPhone: opens the Calendar app's subscribe prompt.
  Future<void> subscribeOnThisPhone() async {
    final url = feedUrl.value;
    if (url == null) return;
    final opened = await launchUrl(
      Uri.parse(calendarFeedWebcalUrl(url)),
      mode: LaunchMode.externalApplication,
    ).catchError((_) => false);
    if (!opened) {
      await copyLink();
      _error('Could not open your calendar. The link is copied, paste it into your calendar app.');
    }
  }

  void _error(String message) => AppSnackbar().show(
    title: 'Calendar sync',
    message: message,
    type: SnackType.error,
  );
}
