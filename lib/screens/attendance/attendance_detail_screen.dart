import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../models/attendance_record_model.dart';
import '../../services/storage_service.dart';
import '../../utils/date_helper.dart';
import '../../widgets/attendance_status_badge.dart';
import '../../widgets/reusable_app_bar.dart';

/// Halaman detail riwayat presensi (untuk Participant maupun Admin).
/// Mengambil foto Base64 dari Firebase Realtime Database jika path tersedia.
class AttendanceDetailScreen extends StatelessWidget {
  final AttendanceRecordModel record;
  final bool isAdminView;

  const AttendanceDetailScreen({
    super.key,
    required this.record,
    this.isAdminView = false,
  });

  @override
  Widget build(BuildContext context) {
    final storageService = StorageService();

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: ReusableAppBar(
        title: isAdminView ? 'Detail Presensi Peserta' : 'Detail Riwayat',
      ),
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
                  record.sessionTitle,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Peserta: ${record.participantName}',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildPhaseCard(
            storageService: storageService,
            title: 'Data Check-in',
            timeText: record.checkInAt != null
                ? DateHelper.formatDateTime(record.checkInAt!)
                : '-',
            status: record.checkInStatus,
            photoPath: record.checkInPhotoPath,
          ),
          const SizedBox(height: 16),
          _buildPhaseCard(
            storageService: storageService,
            title: 'Data Check-out',
            timeText: record.checkOutAt != null
                ? DateHelper.formatDateTime(record.checkOutAt!)
                : 'Belum melakukan check-out',
            status: record.checkOutStatus,
            photoPath: record.checkOutPhotoPath,
          ),
        ],
      ),
    );
  }

  Widget _buildPhaseCard({
    required StorageService storageService,
    required String title,
    required String timeText,
    required String status,
    required String? photoPath,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              AttendanceStatusBadge(status: status),
            ],
          ),
          const SizedBox(height: 8),
          Text('Waktu: $timeText'),
          const SizedBox(height: 12),
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            clipBehavior: Clip.antiAlias,
            child: (photoPath == null || photoPath.isEmpty)
                ? Center(
                    child: Text(
                      'Belum ada lampiran foto',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  )
                : FutureBuilder<Uint8List?>(
                    future: storageService.getAttendancePhotoBytes(photoPath),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            'Gagal memuat foto',
                            style: TextStyle(color: Colors.red.shade600),
                          ),
                        );
                      }
                      final bytes = snapshot.data;
                      if (bytes == null) {
                        return Center(
                          child: Text(
                            'Foto tidak ditemukan',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        );
                      }
                      return Image.memory(bytes, fit: BoxFit.cover);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
