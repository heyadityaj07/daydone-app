class ApiConfig {
  // static const String baseUrl =
  //     'https://us-central1-daydone-83ae0.cloudfunctions.net';
  static const String baseUrl =
      'https://us-central1-daydone-testing.cloudfunctions.net';
  static String get webUrl => baseUrl.contains('testing')
      // ? 'https://daydone-testing.web.app/'
      ? "https://daydonestaging.vercel.app/"
      : 'https://web.daydone.co.uk/';
  // : "https://day-done-day-done.vercel.app/";
  static const String shortUrl = 'https://ddone.co/';
  static const String appUrl = 'https://ddone.app/';
  static const String fallbackUrl = 'https://daydone.app/';

  // Endpoints
  static const String sendInviteEmail = '/sendInviteEmail';
  static const String sendPaymentReminderEmail = '/sendPaymentReminderEmail';
  static const String sendPaymentReminderSMS = '/sendPaymentReminderSMS';
  static const String createConnectPaymentLink = '/createConnectPaymentLink';

  static const String createSMSCheckoutSession = '/createSMSCheckoutSession';
  static const String sendPushNotification = '/sendPushNotification';
  static const String sendCombinedInvoiceEmail = '/sendCombinedInvoiceEmail';
  @Deprecated('Backend has no combined SMS endpoint. Use sendInvoiceSMS callable per job.')
  static const String sendCombinedInvoiceSMS = '/sendCombinedInvoiceSMS';
  static const String fcmV1Url =
      'https://fcm.googleapis.com/v1/projects/daydone-83ae0/messages:send';

  static String get sendInviteEmailUrl => '$baseUrl$sendInviteEmail';
  static String get sendPaymentReminderEmailUrl =>
      '$baseUrl$sendPaymentReminderEmail';
  static String get sendPaymentReminderSMSUrl =>
      '$baseUrl$sendPaymentReminderSMS';
  static String get createConnectPaymentLinkUrl =>
      '$baseUrl$createConnectPaymentLink';
  static String get createSMSCheckoutSessionUrl =>
      '$baseUrl$createSMSCheckoutSession';
  static String get sendPushNotificationUrl => '$baseUrl$sendPushNotification';
  static String get sendCombinedInvoiceEmailUrl =>
      '$baseUrl$sendCombinedInvoiceEmail';
  @Deprecated('Backend has no combined SMS endpoint. Use sendInvoiceSMS callable per job.')
  static String get sendCombinedInvoiceSMSUrl =>
      '$baseUrl$sendCombinedInvoiceSMS';
}
