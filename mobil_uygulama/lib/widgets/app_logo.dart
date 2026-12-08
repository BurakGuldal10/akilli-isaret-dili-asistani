import 'package:flutter/material.dart';

/// Kare tarama vizörü ile el iskeletini birleştiren uygulama logosu
class AppLogo extends StatelessWidget {
  final double size;
  final Color accentColor;
  final Color backgroundColor;

  const AppLogo({
    super.key,
    this.size = 72,
    this.accentColor = const Color(0xFF52B788),
    this.backgroundColor = const Color(0xFF18201E),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: EdgeInsets.all(size * 0.16),
      child: CustomPaint(
        painter: _AppLogoPainter(accentColor: accentColor),
      ),
    );
  }
}

class _AppLogoPainter extends CustomPainter {
  final Color accentColor;

  const _AppLogoPainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final cornerPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65)
      ..strokeWidth = w * 0.06
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final cLen = w * 0.18;
    // Sol üst köşe
    canvas.drawPath(
      Path()
        ..moveTo(0, cLen)
        ..lineTo(0, 0)
        ..lineTo(cLen, 0),
      cornerPaint,
    );
    // Sağ üst köşe
    canvas.drawPath(
      Path()
        ..moveTo(w - cLen, 0)
        ..lineTo(w, 0)
        ..lineTo(w, cLen),
      cornerPaint,
    );
    // Sağ alt köşe
    canvas.drawPath(
      Path()
        ..moveTo(w, h - cLen)
        ..lineTo(w, h)
        ..lineTo(w - cLen, h),
      cornerPaint,
    );
    // Sol alt köşe
    canvas.drawPath(
      Path()
        ..moveTo(cLen, h)
        ..lineTo(0, h)
        ..lineTo(0, h - cLen),
      cornerPaint,
    );

    // El iskeleti çizgileri
    final bonePaint = Paint()
      ..color = accentColor
      ..strokeWidth = w * 0.065
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final wrist = Offset(w * 0.48, h * 0.80);
    final fingers = [
      [Offset(w * 0.28, h * 0.60), Offset(w * 0.20, h * 0.46)],
      [Offset(w * 0.40, h * 0.50), Offset(w * 0.39, h * 0.24)],
      [Offset(w * 0.52, h * 0.46), Offset(w * 0.53, h * 0.18)],
      [Offset(w * 0.64, h * 0.52), Offset(w * 0.68, h * 0.32)],
      [Offset(w * 0.72, h * 0.64), Offset(w * 0.78, h * 0.48)],
    ];

    final nodePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    for (final f in fingers) {
      canvas.drawLine(wrist, f[0], bonePaint);
      canvas.drawLine(f[0], f[1], bonePaint);
      canvas.drawCircle(f[1], w * 0.055, nodePaint);
    }

    canvas.drawCircle(wrist, w * 0.068, nodePaint);
  }

  @override
  bool shouldRepaint(covariant _AppLogoPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}
