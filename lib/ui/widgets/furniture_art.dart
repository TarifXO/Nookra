import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../domain/models.dart';

/// Original procedural artwork. No remote image or third-party artwork required.
class FurnitureArt extends StatelessWidget {
  const FurnitureArt({
    super.key,
    required this.kind,
    required this.color,
    this.room = false,
    this.imageUrl = '',
  });
  final FurnitureKind kind;
  final Color color;
  final bool room;
  final String imageUrl;
  @override
  Widget build(BuildContext context) {
    final art = CustomPaint(
      painter: _FurniturePainter(kind, color, room),
      size: Size.infinite,
    );
    if (imageUrl.isEmpty) {
      return art;
    }
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      cacheWidth: 1200,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, error, trace) => art,
      loadingBuilder: (_, child, progress) => progress == null ? child : art,
    );
  }
}

class _FurniturePainter extends CustomPainter {
  _FurniturePainter(this.kind, this.color, this.room);
  final FurnitureKind kind;
  final Color color;
  final bool room;
  late Canvas c;
  void shape(Rect rect, Color color, [double radius = 8]) {
    c.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius)),
      Paint()..color = color,
    );
  }

  void line(Offset a, Offset b, Color color, double width) {
    c.drawLine(
      a,
      b,
      Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  Color shade(Color value, double factor) => Color.fromRGBO(
    (value.r * 255 * factor).clamp(0, 255).round(),
    (value.g * 255 * factor).clamp(0, 255).round(),
    (value.b * 255 * factor).clamp(0, 255).round(),
    1,
  );
  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    c.save();
    c.scale(size.width / 400, size.height / 340);
    if (room) {
      c.drawRect(
        const Rect.fromLTWH(0, 0, 400, 340),
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFDEDCCD), Color(0xFFF1EADD)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(const Rect.fromLTWH(0, 0, 400, 340)),
      );
      c.drawRect(
        const Rect.fromLTWH(0, 255, 400, 85),
        Paint()..color = const Color(0xFFD8C9B1),
      );
      final arch = Path()
        ..moveTo(238, 255)
        ..lineTo(238, 72)
        ..cubicTo(238, -15, 368, -15, 368, 72)
        ..lineTo(368, 255)
        ..close();
      c.drawPath(arch, Paint()..color = const Color(0xFFEDE7D8));
      line(
        const Offset(302, 25),
        const Offset(302, 255),
        const Color(0xFFD4CCB9),
        3,
      );
      line(
        const Offset(242, 128),
        const Offset(364, 128),
        const Color(0xFFD4CCB9),
        3,
      );
      c.save();
      c.translate(288, 165);
      c.scale(.45);
      _plant();
      c.restore();
      shape(const Rect.fromLTWH(27, 81, 85, 103), const Color(0xFFB6A68D), 2);
      shape(const Rect.fromLTWH(32, 86, 75, 93), const Color(0xFFF4EBDD), 1);
      c.drawCircle(
        const Offset(68, 124),
        24,
        Paint()..color = const Color(0xFFBD8064),
      );
      c.save();
      c.translate(-30, 22);
      c.scale(.95);
      _draw(FurnitureKind.sofa);
      c.restore();
      c.save();
      c.translate(225, 167);
      c.scale(.40);
      _draw(FurnitureKind.table);
      c.restore();
    } else {
      c.drawOval(
        const Rect.fromLTWH(65, 269, 270, 30),
        Paint()
          ..color = Colors.black.withValues(alpha: .09)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13),
      );
      _draw(kind);
    }
    c.restore();
  }

  void _draw(FurnitureKind type) {
    final wood = const Color(0xFF72543D);
    switch (type) {
      case FurnitureKind.chair:
        line(const Offset(123, 239), const Offset(108, 292), wood, 13);
        line(const Offset(278, 239), const Offset(291, 292), wood, 13);
        shape(const Rect.fromLTWH(99, 77, 202, 155), shade(color, .82), 63);
        shape(const Rect.fromLTWH(110, 77, 180, 144), color, 56);
        shape(const Rect.fromLTWH(89, 189, 222, 62), shade(color, .90), 24);
        shape(const Rect.fromLTWH(109, 176, 181, 54), shade(color, 1.08), 23);
        shape(const Rect.fromLTWH(78, 152, 42, 89), shade(color, .93), 20);
        shape(const Rect.fromLTWH(282, 152, 42, 89), shade(color, .80), 20);
        line(
          const Offset(144, 100),
          const Offset(144, 156),
          shade(color, .95),
          2,
        );
        line(
          const Offset(256, 100),
          const Offset(256, 156),
          shade(color, .95),
          2,
        );
      case FurnitureKind.sofa:
        line(const Offset(68, 257), const Offset(63, 282), wood, 10);
        line(const Offset(330, 257), const Offset(336, 282), wood, 10);
        shape(const Rect.fromLTWH(54, 118, 292, 139), shade(color, .82), 32);
        shape(const Rect.fromLTWH(64, 104, 133, 102), color, 28);
        shape(const Rect.fromLTWH(203, 104, 133, 102), shade(color, 1.03), 28);
        shape(const Rect.fromLTWH(58, 198, 284, 63), shade(color, .87), 17);
        shape(const Rect.fromLTWH(68, 188, 129, 42), shade(color, 1.08), 16);
        shape(const Rect.fromLTWH(203, 188, 129, 42), color, 16);
        shape(const Rect.fromLTWH(37, 161, 42, 97), shade(color, .93), 18);
        shape(const Rect.fromLTWH(321, 161, 42, 97), shade(color, .77), 18);
        c.save();
        c.translate(109, 142);
        c.rotate(-.14);
        shape(
          const Rect.fromLTWH(-28, -29, 56, 58),
          const Color(0xFFE7D5BB),
          12,
        );
        c.restore();
      case FurnitureKind.lamp:
        c.drawOval(
          const Rect.fromLTWH(152, 274, 96, 18),
          Paint()..color = shade(color, .70),
        );
        line(
          const Offset(200, 99),
          const Offset(200, 278),
          shade(color, .60),
          7,
        );
        final shadePath = Path()
          ..moveTo(145, 61)
          ..lineTo(255, 61)
          ..lineTo(285, 161)
          ..quadraticBezierTo(200, 184, 115, 161)
          ..close();
        c.drawPath(
          shadePath,
          Paint()
            ..shader = LinearGradient(
              colors: [shade(color, 1.22), color, shade(color, .88)],
            ).createShader(const Rect.fromLTWH(115, 61, 170, 110)),
        );
        c.drawOval(
          const Rect.fromLTWH(145, 55, 110, 14),
          Paint()..color = shade(color, 1.08),
        );
        for (var i = 0; i < 12; i++) {
          line(
            Offset(150 + i * 9.0, 69),
            Offset(122 + i * 14.0, 158),
            Colors.white.withValues(alpha: .15),
            1,
          );
        }
      case FurnitureKind.table:
        line(
          const Offset(126, 173),
          const Offset(114, 284),
          shade(color, .68),
          22,
        );
        line(
          const Offset(272, 173),
          const Offset(284, 284),
          shade(color, .78),
          22,
        );
        line(
          const Offset(202, 185),
          const Offset(202, 277),
          shade(color, .55),
          19,
        );
        c.drawOval(
          const Rect.fromLTWH(75, 115, 250, 100),
          Paint()..color = shade(color, .75),
        );
        c.drawOval(
          const Rect.fromLTWH(75, 107, 250, 100),
          Paint()
            ..shader = LinearGradient(
              colors: [shade(color, 1.35), color],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(const Rect.fromLTWH(75, 107, 250, 100)),
        );
        for (var i = 0; i < 8; i++) {
          c.drawArc(
            Rect.fromLTWH(
              104 + i * 7.0,
              124 + i * 2.0,
              176 - i * 14.0,
              62 - i * 4.0,
            ),
            0,
            math.pi,
            false,
            Paint()
              ..color = shade(color, .9).withValues(alpha: .3)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1,
          );
        }
      case FurnitureKind.vase:
        for (var i = 0; i < 5; i++) {
          final x = 155 + i * 22.0;
          line(
            const Offset(200, 160),
            Offset(x, 35 + (i % 2) * 18.0),
            const Color(0xFF8B8864),
            2,
          );
          c.save();
          c.translate(x, 45 + (i % 2) * 18.0);
          c.rotate((i - 2) * .3);
          c.drawOval(
            const Rect.fromLTWH(-7, -30, 14, 60),
            Paint()..color = const Color(0xFFC2B394),
          );
          c.restore();
        }
        final vase = Path()
          ..moveTo(170, 125)
          ..lineTo(170, 155)
          ..cubicTo(170, 175, 126, 188, 133, 237)
          ..quadraticBezierTo(139, 282, 200, 282)
          ..quadraticBezierTo(261, 282, 267, 237)
          ..cubicTo(274, 188, 230, 175, 230, 155)
          ..lineTo(230, 125)
          ..close();
        c.drawPath(
          vase,
          Paint()
            ..shader = LinearGradient(
              colors: [shade(color, 1.2), color, shade(color, .72)],
            ).createShader(const Rect.fromLTWH(130, 125, 140, 160)),
        );
        c.drawOval(
          const Rect.fromLTWH(170, 119, 60, 12),
          Paint()..color = shade(color, .75),
        );
      case FurnitureKind.shelf:
        shape(const Rect.fromLTWH(105, 40, 12, 250), shade(color, .78), 2);
        shape(const Rect.fromLTWH(283, 40, 12, 250), shade(color, .68), 2);
        for (var i = 0; i < 4; i++) {
          shape(Rect.fromLTWH(101, 64 + i * 68.0, 198, 11), color, 2);
        }
        shape(const Rect.fromLTWH(132, 87, 17, 45), const Color(0xFF75836B), 1);
        shape(const Rect.fromLTWH(153, 93, 13, 39), const Color(0xFFC68C6B), 1);
        shape(const Rect.fromLTWH(170, 83, 18, 49), const Color(0xFFDED0B5), 1);
        shape(
          const Rect.fromLTWH(220, 114, 44, 18),
          const Color(0xFFBA7254),
          6,
        );
        c.save();
        c.translate(110, 107);
        c.scale(.35);
        _plant();
        c.restore();
        shape(
          const Rect.fromLTWH(133, 224, 108, 25),
          const Color(0xFFC8BDA5),
          4,
        );
    }
  }

  void _plant() {
    shape(const Rect.fromLTWH(114, 228, 64, 60), const Color(0xFFBC8E6D), 12);
    line(
      const Offset(145, 246),
      const Offset(145, 70),
      const Color(0xFF75826B),
      4,
    );
    for (var i = 0; i < 6; i++) {
      c.save();
      c.translate(145, 90 + i * 24.0);
      c.rotate(i.isEven ? -.9 : .9);
      c.drawOval(
        const Rect.fromLTWH(-4, -13, 58, 27),
        Paint()
          ..color = i.isEven
              ? const Color(0xFF748569)
              : const Color(0xFF8F9C7C),
      );
      c.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _FurniturePainter old) =>
      old.kind != kind || old.color != color || old.room != room;
}
