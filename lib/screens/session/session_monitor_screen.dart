import 'package:flutter/material.dart';
import '../../models/attendance_record_model.dart';
import '../../models/attendance_session_model.dart';
import '../../services/firestore_service.dart';
import '../../utils/date_helper.dart';
import '../../widgets/attendance_status_badge.dart';
import '../../widgets/reusable_app_bar.dart';
import '../../widgets/state_widgets.dart';
import '../attendance/attendance_detail_screen.dart';

/// Halaman Monitoring Peserta pada suatu sesi untuk Admin (terhubung ke Firestore).
class SessionMonitorScreen extends StatefulWidget {
  final AttendanceSessionModel session;

  const SessionMonitorScreen({super.key, required this.session});

  @override
  State<SessionMonitorScreen> createState() => _SessionMonitorScreenState();
}

class _SessionMonitorScreenState extends State<SessionMonitorScreen> {
  final _firestoreService = FirestoreService();
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: const ReusableAppBar(title: 'Monitoring Peserta'),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.session.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _chip('all', 'Semua'),
                      _chip('on_time', 'Tepat Waktu'),
                      _chip('late', 'Terlambat'),
                      _chip('not_yet', 'Belum Check-out'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<AttendanceRecordModel>>(
              stream:
                  _firestoreService.streamSessionAttendance(widget.session.id),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingIndicator(
                    message: 'Memuat data peserta...',
                  );
                }
                if (snapshot.hasError) {
                  return ErrorState(
                    message: 'Gagal memuat data peserta: ${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }

                final allRecords = snapshot.data ?? [];
                final filtered = allRecords.where((record) {
                  if (_filter == 'on_time') {
                    return record.checkInStatus == 'on_time';
                  }
                  if (_filter == 'late') {
                    return record.checkInStatus == 'late';
                  }
                  if (_filter == 'not_yet') {
                    return record.checkOutStatus == 'not_yet';
                  }
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return const EmptyState(
                    icon: Icons.people_outline,
                    title: 'Belum Ada Data Peserta',
                    subtitle:
                        'Belum ada peserta yang sesuai dengan filter ini.',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final record = filtered[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 0,
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.grey.shade200),
                      ),
                      child: ListTile(
                        title: Text(
                          record.participantName,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                record.checkInAt != null
                                    ? 'Check-in: ${DateHelper.formatTime(record.checkInAt!)}'
                                    : 'Check-in: -',
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  AttendanceStatusBadge(
                                    status: record.checkInStatus,
                                  ),
                                  if (record.checkOutStatus == 'not_yet')
                                    const AttendanceStatusBadge(
                                      status: 'not_yet',
                                    ),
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
                              builder: (_) => AttendanceDetailScreen(
                                record: record,
                                isAdminView: true,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String key, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _filter == key,
        onSelected: (_) => setState(() => _filter = key),
      ),
    );
  }
}
