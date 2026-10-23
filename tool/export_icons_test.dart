import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Rasterizes an original code-drawn vector mark for native platform asset catalogs.
Future<void> icon(String path, int size) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(size / 100);
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 100, 100),
    Paint()..color = const Color(0xFF203F36),
  );
  final leaf = Path()
    ..moveTo(50, 51)
    ..cubicTo(49, 30, 62, 24, 77, 24)
    ..cubicTo(78, 44, 64, 53, 50, 51)
    ..close();
  final lower = Path()
    ..moveTo(50, 65)
    ..cubicTo(27, 66, 20, 50, 24, 35)
    ..cubicTo(42, 35, 52, 47, 50, 65)
    ..close();
  canvas.drawPath(leaf, Paint()..color = const Color(0xFFF0E5CB));
  canvas.drawPath(lower, Paint()..color = const Color(0xFFD2AB82));
  canvas.drawLine(
    const Offset(50, 75),
    const Offset(50, 46),
    Paint()
      ..color = const Color(0xFFF0E5CB)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(data!.buffer.asUint8List());
  image.dispose();
  picture.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('exports original Nookra icons to platform catalogs', () async {
    final contents =
        jsonDecode(
              await File(
                'ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json',
              ).readAsString(),
            )
            as Map;
    for (final entry in contents['images'] as List) {
      final points = double.parse((entry['size'] as String).split('x').first);
      final scale = double.parse(
        (entry['scale'] as String).replaceAll('x', ''),
      );
      await icon(
        'ios/Runner/Assets.xcassets/AppIcon.appiconset/${entry['filename'] as String}',
        (points * scale).round(),
      );
    }
    for (final entry in <String, int>{
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    }.entries) {
      await icon(
        'android/app/src/main/res/mipmap-${entry.key}/ic_launcher.png',
        entry.value,
      );
    }
    for (final size in [192, 512]) {
      await icon('web/icons/Icon-$size.png', size);
      await icon('web/icons/Icon-maskable-$size.png', size);
    }
    await icon('web/favicon.png', 32);
    await icon('assets/brand/nookra-mark.png', 1024);
  });
}
