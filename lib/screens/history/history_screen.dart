import 'package:flutter/material.dart';
import '../../models/attendance_record_model.dart';
import '../../services/firestore_service.dart';
import '../../utils/date_helper.dart';
import '../../widgets/attendance_status_badge.dart';
import '../../widgets/reusable_app_bar.dart';
import '../../widgets/state_widgets.dart';
import '../attendance/attendance_detail_screen.dart';

/// Halaman Riwayat Presensi Pribadi untuk Participant (terhubung ke Firestore).
class HistoryScreen extends StatelessWidget {
  final String userUid;
  final bool embeddedInTab;

  const HistoryScreen({
    super.key,
    required this.userUid,
    this.embeddedInTab = false,
  });

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: ReusableAppBar(
        title: 'Riwayat Presensi',
        showBackButton: !embeddedInTab,
      ),
      body: StreamBuilder<List<AttendanceRecordModel>>(
        stream: firestoreService.streamParticipantHistory(userUid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingIndicator(message: 'Memuat riwayat presensi...');
          }
          if (snapshot.hasError) {
            return ErrorState(
              message: 'Gagal memuat riwayat: ${snapshot.error}',
            );
          }

          final myRecords = snapshot.data ?? [];
          if (myRecords.isEmpty) {
            return const EmptyState(
              icon: Icons.history_toggle_off,
              title: 'Belum Ada Riwayat',
              subtitle: 'Riwayat presensi Anda akan muncul setelah check-in.',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: myRecords.length,
            itemBuilder: (context, index) {
              final record = myRecords[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  title: Text(
                    record.sessionTitle,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          record.checkInAt != null
                              ? 'Check-in: ${DateHelper.formatDateTime(record.checkInAt!)}'
                              : 'Check-in: -',
                        ),
                        Text(
                          record.checkOutAt != null
                              ? 'Check-out: ${DateHelper.formatDateTime(record.checkOutAt!)}'
                              : 'Check-out: Belum dilakukan',
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            AttendanceStatusBadge(status: record.checkInStatus),
                            AttendanceStatusBadge(status: record.checkOutStatus),
                          ],
                        ),
                      ],
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AttendanceDetailScreen(record: record),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
