import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/brand.dart';
import 'core/store_controller.dart';
import 'data/commerce_repository.dart';
import 'data/demo_repository.dart';
import 'data/firebase_repository.dart';

Future<void> bootstrap(Widget Function(StoreController) appBuilder) async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final prefs = await SharedPreferences.getInstance();
    final CommerceRepository repository;
    if (Brand.demo) {
      repository = DemoRepository(prefs);
    } else {
      const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
      const appId = String.fromEnvironment('FIREBASE_APP_ID');
      const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
      const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
      if ([apiKey, appId, projectId, senderId].any((value) => value.isEmpty)) {
        throw StateError(
          'Firebase configuration is missing. See docs/SETUP.md.',
        );
      }
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: apiKey,
          appId: appId,
          projectId: projectId,
          messagingSenderId: senderId,
          storageBucket: String.fromEnvironment('FIREBASE_STORAGE_BUCKET'),
          authDomain: String.fromEnvironment('FIREBASE_AUTH_DOMAIN'),
          iosBundleId: 'com.nookra.nookra',
        ),
      );
      if (const bool.fromEnvironment('APP_CHECK_ENABLED')) {
        await FirebaseAppCheck.instance.activate(
          providerAndroid: kDebugMode
              ? const AndroidDebugProvider()
              : const AndroidPlayIntegrityProvider(),
          providerApple: kDebugMode
              ? const AppleDebugProvider()
              : const AppleAppAttestWithDeviceCheckFallbackProvider(),
          providerWeb: ReCaptchaV3Provider(
            const String.fromEnvironment('RECAPTCHA_SITE_KEY'),
          ),
        );
      }
      final firebase = FirebaseRepository();
      await firebase.refreshIdentity(forceRefresh: false);
      repository = firebase;
    }
    runApp(appBuilder(StoreController(repository, prefs)));
  } catch (error) {
    // Configuration failures stay visible; production never silently uses demo data.
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Brand.paper,
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.settings_suggest_outlined,
                    color: Brand.clay,
                    size: 48,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Nookra setup needs attention',
                    style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Complete the Firebase configuration in docs/SETUP.md, then rebuild.',
                    textAlign: TextAlign.center,
                  ),
                  if (kDebugMode)
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: SelectableText(error.toString()),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
