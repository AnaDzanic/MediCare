import 'package:flutter/material.dart';

import '../consts/app_colors.dart';

class DoctorIllustration extends StatelessWidget {
  const DoctorIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 220,
      height: 220,
      child: CustomPaint(painter: _DoctorIllustrationPainter()),
    );
  }
}

class _DoctorIllustrationPainter extends CustomPainter {
  const _DoctorIllustrationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 220, size.height / 220);

    final background = Paint()..color = const Color(0x33FFFFFF);
    final white = Paint()..color = const Color(0xFFF9FFFF);
    final skin = Paint()..color = const Color(0xFFE9B99D);
    final hair = Paint()..color = AppColors.textDark;
    final teal = Paint()..color = AppColors.primary;
    final darkTeal = Paint()..color = AppColors.primaryDark;
    final accent = Paint()..color = AppColors.accent;
    final softAccent = Paint()..color = const Color(0xFFBDEDE7);
    final detail = Paint()
      ..color = AppColors.textDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawCircle(const Offset(110, 110), 103, background);
    canvas.drawCircle(const Offset(37, 61), 5, Paint()..color = Colors.white);
    canvas.drawCircle(
      const Offset(183, 83),
      4,
      Paint()..color = softAccent.color,
    );
    canvas.drawCircle(const Offset(174, 166), 6, Paint()..color = Colors.white);

    final body = Path()
      ..moveTo(43, 207)
      ..lineTo(49, 176)
      ..quadraticBezierTo(54, 156, 77, 149)
      ..lineTo(94, 143)
      ..lineTo(126, 143)
      ..lineTo(145, 149)
      ..quadraticBezierTo(168, 156, 173, 176)
      ..lineTo(178, 207)
      ..close();
    canvas.drawPath(body, white);

    final shirt = Path()
      ..moveTo(91, 145)
      ..lineTo(110, 164)
      ..lineTo(129, 145)
      ..lineTo(147, 153)
      ..lineTo(136, 207)
      ..lineTo(84, 207)
      ..lineTo(73, 153)
      ..close();
    canvas.drawPath(shirt, teal);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(96, 124, 124, 153),
        const Radius.circular(8),
      ),
      skin,
    );
    canvas.drawOval(const Rect.fromLTRB(74, 57, 146, 137), skin);
    canvas.drawOval(const Rect.fromLTRB(68, 91, 81, 112), skin);
    canvas.drawOval(const Rect.fromLTRB(139, 91, 152, 112), skin);

    final hairShape = Path()
      ..moveTo(73, 96)
      ..quadraticBezierTo(65, 69, 82, 53)
      ..quadraticBezierTo(91, 40, 109, 43)
      ..quadraticBezierTo(136, 39, 148, 61)
      ..quadraticBezierTo(156, 75, 147, 98)
      ..lineTo(139, 83)
      ..quadraticBezierTo(119, 82, 103, 70)
      ..quadraticBezierTo(94, 84, 78, 88)
      ..lineTo(78, 103)
      ..close();
    canvas.drawPath(hairShape, hair);

    final leftLapel = Path()
      ..moveTo(91, 145)
      ..lineTo(106, 164)
      ..lineTo(94, 184)
      ..lineTo(79, 153)
      ..close();
    final rightLapel = Path()
      ..moveTo(129, 145)
      ..lineTo(114, 164)
      ..lineTo(127, 184)
      ..lineTo(141, 153)
      ..close();
    canvas.drawPath(leftLapel, white);
    canvas.drawPath(rightLapel, white);

    canvas.drawLine(const Offset(91, 100), const Offset(99, 100), detail);
    canvas.drawLine(const Offset(121, 100), const Offset(129, 100), detail);
    final smile = Path()
      ..moveTo(99, 117)
      ..quadraticBezierTo(110, 126, 121, 117);
    canvas.drawPath(smile, detail);

    final stethoscope = Path()
      ..moveTo(91, 150)
      ..lineTo(91, 169)
      ..cubicTo(91, 188, 129, 188, 129, 169)
      ..lineTo(129, 157);
    final stethoscopePaint = Paint()
      ..color = darkTeal.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(stethoscope, stethoscopePaint);
    canvas.drawCircle(const Offset(129, 157), 5, accent);
    canvas.drawCircle(const Offset(129, 157), 2, white);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(137, 169, 157, 190),
        const Radius.circular(4),
      ),
      softAccent,
    );
    canvas.drawLine(const Offset(142, 175), const Offset(152, 175), detail);
    canvas.drawLine(const Offset(142, 181), const Offset(150, 181), detail);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DoctorIllustrationPainter oldDelegate) => false;
}
