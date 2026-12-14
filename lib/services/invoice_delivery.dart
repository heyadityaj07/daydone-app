import 'package:cloud_functions/cloud_functions.dart';

/// Calls a Cloud Function by name. Replaceable in tests.
typedef CallFunction =
    Future<void> Function(String name, Map<String, dynamic> payload);

class InvoiceDeliveryResult {
  final List<String> sentVia;

  /// Why a channel (or the whole send) did not go through, if one did not.
  final String? error;

  InvoiceDeliveryResult(this.sentVia, this.error);

  bool get delivered => sentVia.isNotEmpty;
}

Future<void> _callBackend(String name, Map<String, dynamic> payload) async {
  await FirebaseFunctions.instanceFor(
    region: 'us-central1',
  ).httpsCallable(name).call(payload);
}

String backendErrorMessage(Object error) {
  if (error is FirebaseFunctionsException) {
    return error.message ?? error.code;
  }
  return error.toString().replaceFirst('Exception: ', '');
}

/// Why a combined invoice must not be sent, or null. It only exists as an
/// email, so the invoice email preference decides.
String? combinedInvoiceBlocker(Map? preferences, String email) {
  if (preferences?['email'] == false) {
    return 'Combined invoice not sent: invoice email is switched off in your communication settings.';
  }
  if (email.isEmpty) {
    return 'An email address is needed for a combined invoice.';
  }
  return null;
}

/// Generates one job's invoice (a no-op if it exists), then delivers it over
/// the channels the business enabled: email unless switched off, SMS only when
/// switched on. Follows the web Invoice Hub's `deliverInvoice`.
Future<InvoiceDeliveryResult> deliverInvoice({
  required Map<String, dynamic> payload,
  required Map? preferences,
  required String email,
  required String phone,
  CallFunction call = _callBackend,
}) async {
  try {
    await call('sendInvoiceEmail', {...payload, 'generateOnly': true});
  } catch (e) {
    return InvoiceDeliveryResult(
      const [],
      'The invoice could not be generated: ${backendErrorMessage(e)}',
    );
  }

  final emailOn = preferences?['email'] != false;
  final smsOn = preferences?['sms'] == true;
  final channels = {
    if (emailOn && email.isNotEmpty) 'Email': 'sendInvoiceEmail',
    if (smsOn && phone.isNotEmpty) 'SMS': 'sendInvoiceSMS',
  };

  final sent = <String>[];
  final errors = <String>[];
  for (final channel in channels.entries) {
    try {
      // `resend`: the owner asked for this send, so an SMS already sent does
      // not block it. One still being sent does.
      await call(channel.value, {...payload, 'resend': true});
      sent.add(channel.key);
    } catch (e) {
      errors.add('${channel.key}: ${backendErrorMessage(e)}');
    }
  }

  String? error;
  if (errors.isNotEmpty) {
    error = sent.isEmpty
        ? 'The invoice was generated but not sent. ${errors.join(' ')}'
        : errors.join(' ');
  } else if (channels.isEmpty) {
    error = !emailOn && !smsOn
        ? 'The invoice was generated but not sent: invoice email and SMS are both switched off in your communication settings.'
        : 'The invoice was generated but not sent: the customer has no contact details for your enabled invoice methods.';
  }
  return InvoiceDeliveryResult(sent, error);
}
