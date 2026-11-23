import 'package:flutter/foundation.dart';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:googleapis_auth/auth_io.dart' as auth;
import 'package:http/http.dart' as http;

class NotificationService {
  // Service Account details from your JSON for FCM V1
  static const _serviceAccount = {
    "type": "service_account",
    "project_id": "daydone-83ae0",
    "private_key_id": "9e9033f04503a0059b944e8cb897a9e4dcd773ab",
    "private_key":
        "-----BEGIN PRIVATE KEY-----\nMIIEvgIBADANBgkqhkiG9w0BAQEFAASCBKgwggSkAgEAAoIBAQDADuCgdRJyy/VM\nf/H+KHPMHMzYzzZuEZUWCtfcPvg7wZymj/1WZApdWDiq6TQmWLMKeLOJdAfMSEN7\ng4APgkbpOmYrQ0ZKT412dl4Ib8DDlo8m6CAo6LGIt1VPKa7RucRrKe/CZ7+cE5bU\nqwjWmP955Jc1Z0M71wfvixFaDopJyK3y36EKWACKOgHlAPRby/+j/22wckzqB8Z2\ni1ciGRGICRCf+Qq0uyhNNz2pkdMKGLqNHP7UcJtUaffAvxZHXK6VEHiHRKNYBMCz\nhPU7OH7boAdMavlHtoOQApovfMIaQy6Mpx7pJR20izBxguz1sVnmNT2n2N1MpPJT\n+iD6t8mhAgMBAAECggEAF+tibNQtKttIXtw1JTHK5joUsHtHgfgySK9WCLSrpt7r\nUHqbaICHd+5ZCb7cmLAFsGwC9D9dX0MFazh1S7kudV/+wdbxm1ICwiUQ0LKBCqWm\n3jIdG0CL0oVUHHVfs/gTxJhRp4p9/IVwt2Y2cL+tBcnYo9/gqZm+KnEir+7NU03x\ndPtPI4WABrz5OVXT8C3RjqTOSIiUknKbQzXhsHQkblguDGzlcWKfiITA/FEmN5zt\nWOhF5P32sjOy3p4RKYxvgnWpnmavAMxwepIzLVP1CcEsgs/Lb6PD2JoMR/ZOizAf\nbRO5WBlOtmwRUIG97lTeaw4dZkWxTwM9peSIyM1lFwKBgQD+qagccAc/T0C2FM+H\n2I0JHXuD3UwR0AODFftS37XbwTQx3zhcWBf+JFhoTviGmbgim+LvBhjTqsffwO5y\nTTDNcRrojhstyc8dWMm8Jy1ZaaIMy+oxeIfqrlvbMeClU7NYEiYe9E7RBxMQojr1\nmF4lEukgk5cwIhNOPTngwrvq2wKBgQDBEQ+z2mNg4JJZeR/V7Xfwa8rDIFtNETVK\nEZk+/80ldmT9+QQ+Z1dIEPOR/I82w2eCtWwCn+77HvL5f4Qzz1cqXRAWvkwpV0w8\n3xqJSUOwkKo2SFn8U1WGnwbQKDMdgfPgKe9aIlN+58rscXa3cnsyx1SxcM850WNv\nujMsnFgAMwKBgQCrpJYWdLutxDENiIFIQoDsv95cRm/bIaT8WXiHpxjgARy48IcA\nVq/1L3IW/AMuVbVyPjd6e1WIdPc6rMMKb1SRY8aLMBzJg9gBI7L1CkLanQQIM/ip\nV1/koZhv6PJM/FlI5xKikm/9GxOShoXOut/ZhSF0P4YLfywb89Bq2VXnOQKBgF/h\nfD3isEX1YVkD+VaBt3Xz4l+jWxRb/m4JbWTHHveC48bpez0Oj18f5AbVOb6FrotQVBK9oK6gAST9OgeM6goE66+P1D0XuKnmVsRlWTN/tLh+mAnizO+tXHHV9QSrfBUQ\nXmkR8QtuS+2+r6mNNjfSnHH+xzs8jLh47V8zSdTXAoGBAP24kUQif+WXKtkbb8/Q\ncu2b77VG5hBHvq8suHakQFQr9FtDjxEw6pkobNXh5qiTP19UZkiAs50PSg+fPrNi\nJo1eZzy4FBpR1zUsDPNTPLYAouKZKJfUIf/sPRTrWq1ZnTKzpcpYZQmku4lFiqQS\n3T9sQ4bIIPMDN9dkR5UUuai3\n-----END PRIVATE KEY-----\n",
    "client_email":
        "cloud-functions-runner@daydone-83ae0.iam.gserviceaccount.com",
    "client_id": "113105436746858611431",
    "auth_uri": "https://accounts.google.com/o/oauth2/auth",
    "token_uri": "https://oauth2.googleapis.com/token",
    "auth_provider_x509_cert_url": "https://www.googleapis.com/oauth2/v1/certs",
    "client_x509_cert_url":
        "https://www.googleapis.com/robot/v1/metadata/x509/cloud-functions-runner%40daydone-83ae0.iam.gserviceaccount.com",
    "universe_domain": "googleapis.com",
  };

  // Function to get Access Token for FCM V1
  static Future<String> _getAccessToken() async {
    final scopes = ['https://www.googleapis.com/auth/firebase.messaging'];
    final client = await auth.clientViaServiceAccount(
      auth.ServiceAccountCredentials.fromJson(_serviceAccount),
      scopes,
    );
    final accessToken = client.credentials.accessToken.data;
    client.close();
    return accessToken;
  }

  static Future<void> sendPushNotification({
    required List<String> employeeIds,
    required String title,
    required String body,
    required String jobId,
    String type = 'job_assigned',
    String? tenantId,
    String? businessName,
  }) async {
    if (employeeIds.isEmpty) return;

    try {
      // 1. Get Access Token dynamically
      final String accessToken = await _getAccessToken();

      // 2. Fetch FCM tokens from Firestore
      final FirebaseFirestore db = FirebaseFirestore.instance;
      final List<String> tokens = [];

      for (var i = 0; i < employeeIds.length; i += 30) {
        final chunk = employeeIds.sublist(
          i,
          i + 30 > employeeIds.length ? employeeIds.length : i + 30,
        );
        final snap = await db
            .collection('users')
            .where(FieldPath.documentId, whereIn: chunk)
            .get();

        for (var doc in snap.docs) {
          final token = (doc.data())['fcmToken'] as String?;
          if (token != null && token.isNotEmpty) {
            tokens.add(token);
          }
        }
      }

      if (tokens.isEmpty) {
        debugPrint('NotificationService: No FCM tokens found for target employees.');
        return;
      }

      debugPrint('NotificationService: Sending to ${tokens.length} tokens...');

      // 3. Send using FCM V1 API
      final fcmUrl =
          'https://fcm.googleapis.com/v1/projects/${_serviceAccount['project_id']}/messages:send';

      for (var token in tokens) {
        final response = await http.post(
          Uri.parse(fcmUrl),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $accessToken',
          },
          body: jsonEncode({
            'message': {
              'token': token,
              'notification': {'title': title, 'body': body},
              'data': {
                'jobId': jobId,
                'tenantId': tenantId ?? '',
                'businessName': businessName ?? '',
                'type': type,
              },
            },
          }),
        );
        debugPrint(
          'NotificationService: Token $token Response: ${response.statusCode} ${response.body}',
        );
      }
      debugPrint('NotificationService: Push notification process complete.');
    } catch (e) {
      debugPrint('Error sending push notification: $e');
    }
  }
}
