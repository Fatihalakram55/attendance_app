import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/attendance_session_model.dart';
import '../../models/user_model.dart';
import '../../services/firestore_service.dart';
import '../../services/permission_service.dart';
import '../../services/storage_service.dart';
import '../../utils/date_helper.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/reusable_app_bar.dart';

/// Halaman Check-in / Check-out dengan pengambilan foto kamera, preview foto,
/// kompresi, upload Base64 ke Firebase Realtime Database, dan simpan presensi ke Firestore.
class AttendanceScreen extends StatefulWidget {
  final AttendanceSessionModel session;
  final UserModel participant;
  final bool isCheckOut;

  const AttendanceScreen({
    super.key,
    required this.session,
    required this.participant,
    required this.isCheckOut,
  });

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _picker = ImagePicker();
  final _permissionService = PermissionService();
  final _storageService = StorageService();
  final _firestoreService = FirestoreService();

  Uint8List? _photoBytes;
  bool _isSubmitting = false;

  Future<void> _takePhoto() async {
    final granted = await _permissionService.requestCameraPermission();
    if (!granted) {
      if (!mounted) return;
      final permanent = await _permissionService.isCameraPermanentlyDenied();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            permanent
                ? 'Izin kamera ditolak permanen. Aktifkan di Pengaturan perangkat.'
                : 'Izin kamera diperlukan untuk mengambil foto presensi.',
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }

    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 800,
        imageQuality: 75,
      );
      if (photo != null) {
        final bytes = await photo.readAsBytes();
        if (mounted) {
          setState(() => _photoBytes = bytes);
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka kamera: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> _submitAttendance() async {
    if (_photoBytes == null) return;

    setState(() => _isSubmitting = true);
    try {
      // 1. Kompres foto dan upload Base64 ke Firebase Realtime Database.
      final photoPath = await _storageService.uploadAttendancePhoto(
        imageBytes: _photoBytes!,
        sessionId: widget.session.id,
        participantUid: widget.participant.uid,
        isCheckOut: widget.isCheckOut,
      );

      // 2. Simpan data presensi (waktu server & status) ke Cloud Firestore.
      if (widget.isCheckOut) {
        await _firestoreService.submitCheckOut(
          session: widget.session,
          participantUid: widget.participant.uid,
          photoPath: photoPath,
        );
      } else {
        await _firestoreService.submitCheckIn(
          session: widget.session,
          participant: widget.participant,
          photoPath: photoPath,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isCheckOut
                ? 'Check-out berhasil disimpan!'
                : 'Check-in berhasil disimpan!',
          ),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengirim presensi: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final actionTitle = widget.isCheckOut ? 'Check-out' : 'Check-in';

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: ReusableAppBar(title: 'Presensi $actionTitle'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.session.title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Lokasi: ${widget.session.location}',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Waktu perangkat: ${DateHelper.formatDateTime(DateTime.now())}',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Foto Bukti Kehadiran',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Container(
            height: 260,
            decoration: BoxDecoration(
              color: _photoBytes != null ? Colors.black : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _photoBytes != null
                    ? Colors.blue.shade300
                    : Colors.grey.shade300,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: _photoBytes != null
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.memory(
                        _photoBytes!,
                        fit: BoxFit.cover,
                      ),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: ElevatedButton.icon(
                          onPressed: _isSubmitting ? null : _takePhoto,
                          icon: const Icon(Icons.camera_alt_outlined, size: 18),
                          label: const Text('Foto Ulang'),
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.camera_alt_outlined,
                        size: 56,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Belum ada foto yang diambil',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 16),
          if (_photoBytes == null)
            CustomButton(
              text: 'Buka Kamera',
              icon: Icons.camera_alt,
              isOutlined: true,
              onPressed: _isSubmitting ? null : _takePhoto,
            ),
          const SizedBox(height: 16),
          CustomButton(
            text: 'Konfirmasi $actionTitle',
            icon: Icons.check_circle_outline,
            isLoading: _isSubmitting,
            onPressed: _photoBytes != null ? _submitAttendance : null,
          ),
        ],
      ),
    );
  }
}
