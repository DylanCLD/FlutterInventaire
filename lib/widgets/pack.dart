import 'package:flutter/material.dart';
import '../data/product.dart';
import '../ui.dart';

/// Small vector labels. No network lookup and no full-size bitmap to decode in a row.
class PackIcon extends StatelessWidget {
  const PackIcon(this.kind, {super.key, this.size = 46});
  final Pack kind;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xfff6f7fa),
      borderRadius: radius(10),
    ),
    child: kind == Pack.box
        ? Icon(LucideIcons.package, size: size * .54, color: muted)
        : CustomPaint(size: Size.square(size), painter: _PackPainter(kind)),
  );
}

class _PackPainter extends CustomPainter {
  const _PackPainter(this.kind);
  final Pack kind;
  @override
  bool shouldRepaint(_PackPainter old) => old.kind != kind;
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 64);
    Paint fill(Color color) => Paint()..color = color;
    void box(
      double l,
      double t,
      double w,
      double h,
      Color color, [
      double r = 0,
    ]) => c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(l, t, w, h), Radius.circular(r)),
      fill(color),
    );
    void shade(double x, double y, double w, double h, [double r = 2]) {
      final area = Rect.fromLTWH(x, y, w, h);
      c.drawRRect(
        RRect.fromRectAndRadius(area, Radius.circular(r)),
        Paint()
          ..shader = const LinearGradient(
            colors: [
              Color(0x43000000),
              Color(0x38ffffff),
              Color(0x00ffffff),
              Color(0x08000000),
              Color(0x49000000),
            ],
            stops: [0, .16, .35, .74, 1],
          ).createShader(area),
      );
    }

    void shape(List<Offset> points, Color color) =>
        c.drawPath(Path()..addPolygon(points, true), fill(color));
    void disc(double x, double y, double r, Color color) =>
        c.drawCircle(Offset(x, y), r, fill(color));
    void rotated(double angle, VoidCallback draw) {
      c.save();
      c.translate(32, 32);
      c.rotate(angle);
      c.translate(-32, -32);
      draw();
      c.restore();
    }

    const silver = Color(0xffb3bec8),
        steel = Color(0xff7d8a99),
        scarlet = Color(0xffe23b45),
        yellow = Color(0xffffc933),
        leaf = Color(0xff2f9e62),
        wood = Color(0xffc98a4b),
        teal = Color(0xff1aa6a0);
    c.drawOval(
      const Rect.fromLTWH(17, 54, 30, 4),
      fill(const Color(0x24000000))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    switch (kind) {
      case Pack.bottle:
        box(27, 7, 11, 8, scarlet, 2);
        shape(const [
          Offset(28, 14),
          Offset(37, 14),
          Offset(47, 25),
          Offset(17, 25),
        ], blue);
        box(16, 22, 32, 34, blue, 5);
        box(38, 18, 5, 12, const Color(0xfff6f7fa), 2);
        box(20, 34, 24, 14, white, 2);
        box(23, 38, 18, 2.5, blue, 1);
        box(23, 43, 11, 2.5, silver, 1);
        shade(16, 22, 32, 34, 5);
      case Pack.spray:
        box(24, 8, 18, 8, scarlet, 2);
        box(17, 9, 8, 4, scarlet, 1);
        shape(const [
          Offset(25, 16),
          Offset(29, 16),
          Offset(25, 25),
          Offset(21, 24),
        ], scarlet);
        box(29, 15, 9, 8, const Color(0xffdce6f0), 1);
        box(21, 22, 24, 34, teal, 6);
        box(24, 33, 18, 14, white, 2);
        disc(33, 40, 4, teal);
        shade(21, 22, 24, 34, 6);
      case Pack.soap:
        box(30, 8, 5, 12, silver, 1);
        box(20, 8, 15, 4, silver, 2);
        box(25, 18, 15, 5, steel, 2);
        box(18, 22, 29, 34, const Color(0xffe58fae), 7);
        box(22, 32, 21, 14, white, 3);
        disc(29, 39, 3, const Color(0xffe58fae));
        disc(36, 38, 4, const Color(0xfff6c6d6));
        shade(18, 22, 29, 34, 6);
      case Pack.sponge:
        rotated(-.16, () {
          box(10, 22, 44, 23, yellow, 4);
          box(10, 22, 44, 8, leaf, 3);
          for (final (x, y, r) in [
            (17.0, 36.0, 2.0),
            (26.0, 40.0, 1.5),
            (33.0, 35.0, 2.2),
            (42.0, 39.0, 1.8),
            (48.0, 34.0, 1.4),
          ]) {
            disc(x, y, r, const Color(0xffdfa214));
          }
        });
      case Pack.broom:
        rotated(.3, () {
          box(30, 4, 4, 36, wood, 2);
          box(19, 37, 26, 7, scarlet, 3);
          for (double x = 20; x < 44; x += 3) {
            box(x, 43, 2, 13, yellow, 1);
          }
        });
      case Pack.paper:
        box(15, 13, 34, 42, const Color(0xfff0f3f8), 4);
        c.drawOval(const Rect.fromLTWH(15, 8, 34, 12), fill(white));
        c.drawOval(const Rect.fromLTWH(26, 11, 12, 6), fill(wood));
        for (final y in [28.0, 41.0]) {
          box(15, y, 34, 1, silver);
        }
        shade(15, 14, 34, 41, 4);
      case Pack.paint:
        c.drawArc(
          const Rect.fromLTWH(15, 5, 34, 34),
          3.14,
          3.14,
          false,
          Paint()
            ..color = steel
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        box(13, 20, 38, 36, silver, 3);
        box(13, 28, 38, 20, blue);
        box(11, 18, 42, 5, steel, 2);
        box(18, 20, 8, 17, scarlet, 4);
        box(18, 18, 24, 4, scarlet, 2);
        box(31, 20, 5, 10, scarlet, 2.5);
        shade(13, 20, 38, 36, 3);
      case Pack.brush:
        rotated(.5, () {
          box(28, 5, 8, 24, wood, 4);
          box(21, 27, 22, 10, silver, 1);
          box(22, 37, 20, 17, const Color(0xff3b2f2a), 2);
          box(22, 47, 20, 8, blue, 2);
        });
      case Pack.glue:
        rotated(.35, () {
          shape(const [
            Offset(30, 5),
            Offset(34, 5),
            Offset(37, 16),
            Offset(27, 16),
          ], scarlet);
          box(22, 16, 20, 34, yellow, 3);
          box(20, 49, 24, 6, steel, 1);
          box(25, 24, 14, 16, white, 2);
          shade(22, 16, 20, 34, 3);
        });
      case Pack.tool:
        rotated(.6, () {
          box(29, 20, 7, 37, wood, 3);
          box(18, 9, 28, 11, steel, 2);
          shape(const [Offset(18, 9), Offset(18, 20), Offset(8, 12)], steel);
          box(29, 18, 7, 5, silver, 1);
        });
      case Pack.screw:
        rotated(.55, () {
          box(21, 8, 22, 7, steel, 3);
          box(30, 8, 4, 3, ink);
          shape(const [
            Offset(27, 15),
            Offset(37, 15),
            Offset(35, 46),
            Offset(32, 57),
            Offset(29, 46),
          ], silver);
          for (double y = 20; y < 46; y += 5) {
            shape([
              Offset(25, y + 2),
              Offset(39, y - 1),
              Offset(39, y + 1),
              Offset(25, y + 4),
            ], steel);
          }
        });
      case Pack.lock:
        c.drawArc(
          const Rect.fromLTWH(21, 9, 22, 30),
          3.14,
          3.14,
          false,
          Paint()
            ..color = steel
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5,
        );
        box(15, 25, 34, 30, yellow, 5);
        disc(32, 37, 4, ink);
        box(30.5, 38, 3, 9, ink, 1);
        shade(15, 25, 34, 30, 5);
      case Pack.bulb:
        disc(32, 25, 17, const Color(0xffffdf7a));
        disc(27, 20, 5, const Color(0x99ffffff));
        shape(const [
          Offset(22, 37),
          Offset(42, 37),
          Offset(38, 45),
          Offset(26, 45),
        ], const Color(0xffffdf7a));
        for (final y in [44.0, 48.0, 52.0]) {
          box(26, y, 12, 3, steel, 1.5);
        }
      case Pack.battery:
        for (final x in [16.0, 34.0]) {
          box(x + 4, 9, 6, 5, steel, 1);
          box(x, 13, 14, 43, ink, 2);
          box(x, 13, 14, 13, wood, 2);
          box(x + 4, 33, 6, 2, white);
          box(x + 6, 31, 2, 6, white);
          shade(x, 13, 14, 43);
        }
      case Pack.pan:
        box(43, 30, 19, 5, ink, 2.5);
        disc(26, 33, 21, steel);
        disc(26, 33, 17, const Color(0xff333c4d));
        disc(26, 33, 12, const Color(0xff3e495c));
      case Pack.candle:
        box(22, 24, 20, 32, const Color(0xfff6ead0), 2);
        box(31, 18, 2, 7, ink);
        c.drawPath(
          Path()
            ..moveTo(32, 5)
            ..quadraticBezierTo(40, 15, 32, 20)
            ..quadraticBezierTo(24, 15, 32, 5),
          fill(const Color(0xfff39811)),
        );
        shade(22, 24, 20, 32);
      case Pack.plant:
        box(30.5, 22, 3, 18, leaf, 1);
        c.drawOval(const Rect.fromLTWH(15, 13, 17, 12), fill(leaf));
        c.drawOval(
          const Rect.fromLTWH(32, 9, 17, 13),
          fill(const Color(0xff46b87a)),
        );
        box(16, 36, 32, 6, const Color(0xffb85c38), 1);
        shape(const [
          Offset(19, 42),
          Offset(45, 42),
          Offset(41, 56),
          Offset(23, 56),
        ], const Color(0xffcf6f47));
      case Pack.aerosol:
        box(27, 7, 10, 7, scarlet, 2);
        box(24, 13, 16, 5, silver, 2);
        box(20, 17, 24, 39, leaf, 4);
        disc(32, 35, 9, white);
        c.drawOval(const Rect.fromLTWH(29, 29, 6, 12), fill(ink));
        for (final y in [31.0, 35.0, 39.0]) {
          box(26, y, 12, 1.2, ink);
        }
        shade(20, 17, 24, 39, 4);
      case Pack.box:
        break;
    }
  }
}
