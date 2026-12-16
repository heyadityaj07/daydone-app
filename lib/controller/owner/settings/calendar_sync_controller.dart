import 'dart:io' show Platform;

import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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
  static const _storage = FlutterSecureStorage();

  final RxBool isLoading = true.obs;
  final RxBool isBusy = false.obs;

  /// The feed address on this device, or null when no link was made here.
  final RxnString feedUrl = RxnString();

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;
  String get _storageKey => 'calendar_feed_url_${_uid ?? ''}';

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
      if (_uid != null) feedUrl.value = await _storage.read(key: _storageKey);
    } catch (e) {
      debugPrint('CalendarSync: could not read stored link: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// Create a link, or replace the current one. The old link stops working.
  Future<void> createLink() async {
    if (isBusy.value || _uid == null) return;
    isBusy.value = true;
    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('createCalendarFeedLink')
          .call();
      final url = (result.data as Map)['url'] as String?;
      if (url == null || !url.startsWith('https://')) {
        throw StateError('Unexpected response');
      }
      await _storage.write(key: _storageKey, value: url);
      feedUrl.value = url;
    } catch (e) {
      debugPrint('CalendarSync: create failed: $e');
      _error('Could not create the link. Check your connection and try again.');
    } finally {
      isBusy.value = false;
    }
  }

  /// Turn the link off. Phone calendars stop updating from it.
  Future<void> turnOff() async {
    if (isBusy.value || _uid == null) return;
    isBusy.value = true;
    try {
      await FirebaseFunctions.instance
          .httpsCallable('revokeCalendarFeedLink')
          .call();
      await _storage.delete(key: _storageKey);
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
