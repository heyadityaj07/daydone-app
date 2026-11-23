import 'package:day_done/controller/owner/auth_controller/onboardingcontroller.dart';
import 'package:day_done/controller/session_controller.dart';
import 'package:day_done/controller/subscription_controller.dart';
import 'package:day_done/firebase_options.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/services/deep_link_service.dart';
import 'package:day_done/services/fcm_service.dart';
import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    debugPrint('App Starting...');
    await AppPreferences.init();
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

    if (kIsWeb) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } else {
      await Firebase.initializeApp();
    }
    debugPrint('Firebase Initialized');
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    FCMService.instance.initialize().catchError((e) {
      debugPrint('FCM Init Error: $e');
    });

    DeepLinkService.instance.initialize().catchError((e) {
      debugPrint('Deep Link Init Error: $e');
    });

    final facebookAppEvents = FacebookAppEvents();
    facebookAppEvents
        .getAnonymousId()
        .then((id) {
          debugPrint('Facebook SDK Initialized. Anonymous ID: $id');
        })
        .catchError((e) {
          debugPrint('Facebook SDK Init Error: $e');
        });

    _initializeControllers();
    runApp(const MyApp());
    debugPrint('runApp called');
  } catch (e, stack) {
    debugPrint('CRITICAL STARTUP ERROR: $e');
    debugPrint(stack.toString());

    // Show a fallback error app if possible
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text('App failed to start: $e\n\nPlease check logs.'),
            ),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    // Determine initial theme mode
    String savedMode = AppPreferences.getThemeMode();
    ThemeMode initialMode = ThemeMode.system;
    if (savedMode == 'light') initialMode = ThemeMode.light;
    if (savedMode == 'dark') initialMode = ThemeMode.dark;

    return GetMaterialApp(
      title: 'DayDone',
      themeMode: initialMode, // Use saved theme mode
      theme: ThemeData(
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        appBarTheme: const AppBarTheme(
          systemOverlayStyle: SystemUiOverlayStyle.dark,
        ),
        useMaterial3: false,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        appBarTheme: const AppBarTheme(
          systemOverlayStyle: SystemUiOverlayStyle.light,
        ),
        useMaterial3: false,
      ),
      initialRoute: Routes.splash,
      getPages: Routes.pages,
      debugShowCheckedModeBanner: false,
    );
  }
}

void _initializeControllers() {
  Get.put(OnboardingController());
  Get.put(SessionController());
  Get.put(SubscriptionController());
}
