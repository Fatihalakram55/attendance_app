import 'dart:convert';
import 'dart:typed_data';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

/// Service untuk mengompres foto presensi dan menyimpannya ke
/// Firebase Realtime Database dalam format Base64 sesuai PRD Bagian 6.4.
class StorageService {
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  /// Mengompres byte foto agar ukurannya ringan lalu mengunggahnya ke Realtime Database.
  /// Menggunakan `Uint8List` agar kompatibel di Android, iOS, maupun Flutter Web.
  Future<String> uploadAttendancePhoto({
    required Uint8List imageBytes,
    required String sessionId,
    required String participantUid,
    required bool isCheckOut,
  }) async {
    Uint8List finalBytes = imageBytes;

    try {
      // Kompres foto ke lebar/tinggi maksimal 480px dengan kualitas 60%.
      final compressedBytes = await FlutterImageCompress.compressWithList(
        imageBytes,
        minWidth: 480,
        minHeight: 480,
        quality: 60,
      );
      if (compressedBytes.isNotEmpty) {
        finalBytes = compressedBytes;
      }
    } catch (_) {
      // Jika kompresi tidak didukung di platform tertentu, gunakan byte asli
      // (ImagePicker sudah membatasi ukuran dengan maxWidth/imageQuality).
      finalBytes = imageBytes;
    }

    final String base64Image = base64Encode(finalBytes);
    final String photoType = isCheckOut ? 'checkout' : 'checkin';
    final String storagePath =
        'attendance_photos/$sessionId/$participantUid/$photoType';

    await _database.ref(storagePath).set({
      'imageBase64': base64Image,
      'participantUid': participantUid,
      'sessionId': sessionId,
      'type': photoType,
      'updatedAt': ServerValue.timestamp,
    });

    return storagePath;
  }

  /// Mengambil data foto Base64 dari Realtime Database dan mengubahnya menjadi [Uint8List]
  /// agar dapat ditampilkan menggunakan `Image.memory(...)`.
  Future<Uint8List?> getAttendancePhotoBytes(String storagePath) async {
    if (storagePath.isEmpty) return null;

    final snapshot = await _database.ref(storagePath).get();
    if (!snapshot.exists || snapshot.value == null) return null;

    final value = snapshot.value;
    if (value is Map && value['imageBase64'] is String) {
      final base64String = value['imageBase64'] as String;
      return base64Decode(base64String);
    }
    return null;
  }
}
