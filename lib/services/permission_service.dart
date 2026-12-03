import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:permission_handler/permission_handler.dart';

/// Service untuk mengelola izin perangkat (seperti izin kamera).
class PermissionService {
  /// Meminta izin kamera dari pengguna.
  /// Pada Flutter Web, izin ditangani langsung oleh browser sehingga mengembalikan `true`.
  Future<bool> requestCameraPermission() async {
    if (kIsWeb) return true;

    final status = await Permission.camera.status;
    if (status.isGranted) return true;

    final result = await Permission.camera.request();
    return result.isGranted;
  }

  /// Mengecek apakah izin kamera ditolak permanen sehingga pengguna perlu diarahkan ke Settings.
  Future<bool> isCameraPermanentlyDenied() async {
    if (kIsWeb) return false;
    return Permission.camera.isPermanentlyDenied;
  }
}
