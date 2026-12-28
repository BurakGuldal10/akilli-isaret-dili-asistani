import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/hand_landmarker_service.dart';

/// Tespit edilen 21 eklem noktasını ve kemik bağlantılarını `BoxFit.cover`
/// ölçeklemesiyle kamera önizlemesi üzerine çizer.
class HandSkeletonPainter extends CustomPainter {
  final HandLandmarksResult result;
  final Color primaryColor;
  final Color secondaryColor;
  final bool showBoundingBox;

  const HandSkeletonPainter({
    required this.result,
    required this.primaryColor,
    required this.secondaryColor,
    this.showBoundingBox = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!result.hasHands ||
        result.imageWidth <= 0 ||
        result.imageHeight <= 0 ||
        size.width <= 0 ||
        size.height <= 0) {
      return;
    }

    final double imageAspect = result.imageWidth / result.imageHeight;
    final double canvasAspect = size.width / size.height;

    final double renderWidth;
    final double renderHeight;
    final double offsetX;
    final double offsetY;

    if (imageAspect > canvasAspect) {
      renderHeight = size.height;
      renderWidth = size.height * imageAspect;
      offsetX = (size.width - renderWidth) / 2.0;
      offsetY = 0.0;
    } else {
      renderWidth = size.width;
      renderHeight = size.width / imageAspect;
      offsetX = 0.0;
      offsetY = (size.height - renderHeight) / 2.0;
    }

    Offset toCanvas(HandLandmarkPoint pt) => Offset(
          offsetX + pt.x * renderWidth,
          offsetY + pt.y * renderHeight,
        );

    final bonePaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.92)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final jointPaint = Paint()
      ..color = secondaryColor
      ..style = PaintingStyle.fill;

    final tipPaint = Paint()
      ..color = const Color(0xFF6EE7B7)
      ..style = PaintingStyle.fill;

    const tipIndices = {4, 8, 12, 16, 20};

    for (final hand in result.hands) {
      if (hand.points.length < 21) continue;

      if (showBoundingBox) {
        final box = hand.boundingBox;
        if (box != null) {
          final rect = Rect.fromLTRB(
            offsetX + box.left * renderWidth - 10,
            offsetY + box.top * renderHeight - 10,
            offsetX + box.right * renderWidth + 10,
            offsetY + box.bottom * renderHeight + 10,
          );
          final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(16));
          canvas.drawRRect(
            rrect,
            Paint()
              ..color = primaryColor.withValues(alpha: 0.10)
              ..style = PaintingStyle.fill,
          );
          canvas.drawRRect(
            rrect,
            Paint()
              ..color = primaryColor.withValues(alpha: 0.72)
              ..strokeWidth = 2.0
              ..style = PaintingStyle.stroke,
          );
        }
      }

      for (final pair in HandLandmarksResult.boneConnections) {
        final a = hand.points[pair[0]];
        final b = hand.points[pair[1]];
        if (!a.isValid || !b.isValid) continue;
        canvas.drawLine(toCanvas(a), toCanvas(b), bonePaint);
      }

      for (int i = 0; i < hand.points.length; i++) {
        final pt = hand.points[i];
        if (!pt.isValid) continue;
        final center = toCanvas(pt);
        final isTip = tipIndices.contains(i);
        final outerR = isTip ? 6.5 : 5.0;
        final innerR = isTip ? 4.2 : 3.2;

        canvas.drawCircle(center, outerR, borderPaint);
        canvas.drawCircle(center, innerR, isTip ? tipPaint : jointPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant HandSkeletonPainter oldDelegate) =>
      oldDelegate.result != result ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.secondaryColor != secondaryColor ||
      oldDelegate.showBoundingBox != showBoundingBox;
}

/// Hedef harf sabit tutulduğunda dolan onay halkası.
class LiveHoldProgressRing extends StatelessWidget {
  final double progress;
  final String targetLetter;
  final Color accent;
  final bool confirmed;

  const LiveHoldProgressRing({
    super.key,
    required this.progress,
    required this.targetLetter,
    required this.accent,
    this.confirmed = false,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    final ringColor = confirmed ? const Color(0xFF6EE7B7) : accent;
    final percent = math.min(100, (clamped * 100).round());

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: ringColor.withValues(alpha: 0.7),
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 78,
            height: 78,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 78,
                  height: 78,
                  child: CircularProgressIndicator(
                    value: clamped,
                    strokeWidth: 6,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    valueColor: AlwaysStoppedAnimation<Color>(ringColor),
                  ),
                ),
                Text(
                  confirmed ? '✓' : targetLetter,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: confirmed ? const Color(0xFF6EE7B7) : Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            confirmed ? 'Onaylandı ✓' : 'Sabit tut (%$percent)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: confirmed ? const Color(0xFF6EE7B7) : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
