import 'package:flutter/material.dart';

abstract final class Brand {
  static const name = 'Nookra';
  static const nameAr = 'نوكرا';
  static const currency = 'EGP';
  static const supportEmail = String.fromEnvironment(
    'SUPPORT_EMAIL',
    defaultValue: 'support@your-store.example',
  );
  static const demo = bool.fromEnvironment('DEMO_MODE', defaultValue: true);
  static const storageUploadsEnabled = bool.fromEnvironment(
    'STORAGE_UPLOADS_ENABLED',
  );
  static const maxOrderLines = 8;
  static const firebaseRegion = String.fromEnvironment(
    'FIREBASE_REGION',
    defaultValue: 'europe-west1',
  );
  static const ink = Color(0xFF203F36);
  static const clay = Color(0xFFBA7254);
  static const paper = Color(0xFFF8F5EF);
  static const muted = Color(0xFF7B8179);
  static const line = Color(0xFFE7E5DC);
}
