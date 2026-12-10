import 'dart:io';

/// Mobil/masaüstü platformlarda kamera tarafından önbelleğe yazılan geçici dosyayı siler.
Future<void> deleteTempFile(String path) async {
  try {
    if (path.isEmpty) return;
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  } catch (_) {}
}
