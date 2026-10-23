import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:nookra/data/demo_catalog.dart';

void main() {
  test('exports original catalog for the Firebase seed tool', () async {
    await Directory('seed').create(recursive: true);
    await File('seed/products.json').writeAsString(
      const JsonEncoder.withIndent('  ').convert(
        demoProducts
            .map((product) => {'id': product.id, ...product.toJson()})
            .toList(),
      ),
    );
  });
}
