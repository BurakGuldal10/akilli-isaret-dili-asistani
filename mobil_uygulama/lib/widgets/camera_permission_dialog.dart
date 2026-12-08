import 'package:flutter/material.dart';
import '../core/app_theme.dart';

/// Kamera İzni (Seçenek 2): Ortalanmış sade kart penceresi
class CameraPermissionDialog extends StatelessWidget {
  final AppPalette palette;
  final VoidCallback onAllow;
  final VoidCallback onCancel;

  const CameraPermissionDialog({
    super.key,
    required this.palette,
    required this.onAllow,
    required this.onCancel,
  });

  static Future<bool?> show(BuildContext context, AppPalette palette) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => CameraPermissionDialog(
        palette: palette,
        onAllow: () => Navigator.of(ctx).pop(true),
        onCancel: () => Navigator.of(ctx).pop(false),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: palette.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: palette.accentSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.camera_alt_outlined,
                color: palette.accent,
                size: 26,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Kamera Erişimi',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: palette.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Canlı pratik yapabilmeniz için kamera izni gereklidir. Görüntüler yalnızca cihazınızda işlenir.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: palette.muted,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onCancel,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      side: BorderSide(color: palette.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Vazgeç',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: palette.muted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onAllow,
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: palette.accent,
                      foregroundColor: palette.accentText,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'İzin Ver',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
