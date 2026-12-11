import 'package:flutter/material.dart';

class AppBackdrop extends StatelessWidget {
  final Widget child;

  const AppBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFDDF3ED), Color(0xFFECECF8), Color(0xFFDFF0F5)],
              stops: [0, 0.52, 1],
            ),
          ),
        ),
        const Positioned.fill(child: CustomPaint(painter: _BackdropPainter())),
        child,
      ],
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      Offset(size.width * 0.96, size.height * 0.12),
      size.width * 0.44,
      Paint()..color = const Color(0x428EDFD1),
    );
    canvas.drawCircle(
      Offset(size.width * 0.02, size.height * 0.66),
      size.width * 0.38,
      Paint()..color = const Color(0x34B9ACEB),
    );
    canvas.drawCircle(
      Offset(size.width * 0.94, size.height * 0.92),
      size.width * 0.34,
      Paint()..color = const Color(0x30F0C3AC),
    );
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter oldDelegate) => false;
}
