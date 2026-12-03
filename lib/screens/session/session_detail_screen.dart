import 'package:flutter/material.dart';
import '../../models/attendance_record_model.dart';
import '../../models/attendance_session_model.dart';
import '../../models/user_model.dart';
import '../../services/firestore_service.dart';
import '../../utils/date_helper.dart';
import '../../widgets/attendance_status_badge.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/reusable_app_bar.dart';
import '../../widgets/state_widgets.dart';
import '../attendance/attendance_detail_screen.dart';
import '../attendance/attendance_screen.dart';
import 'session_form_screen.dart';
import 'session_monitor_screen.dart';

/// Halaman detail informasi sesi presensi yang memantau perubahan data sesi
/// serta status check-in/check-out peserta secara real-time dari Firestore.
class SessionDetailScreen extends StatelessWidget {
  final String sessionId;
  final UserModel currentUser;
  final bool isAdmin;

  const SessionDetailScreen({
    super.key,
    required this.sessionId,
    required this.currentUser,
    required this.isAdmin,
  });

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();

    return StreamBuilder<AttendanceSessionModel?>(
      stream: firestoreService.streamSessionById(sessionId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            appBar: ReusableAppBar(title: 'Detail Sesi'),
            body: LoadingIndicator(message: 'Memuat detail sesi...'),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: const ReusableAppBar(title: 'Detail Sesi'),
            body: ErrorState(message: 'Gagal memuat sesi: ${snapshot.error}'),
          );
        }

        final session = snapshot.data;
        if (session == null) {
          return const Scaffold(
            appBar: ReusableAppBar(title: 'Detail Sesi'),
            body: EmptyState(
              title: 'Sesi Tidak Ditemukan',
              subtitle: 'Data sesi mungkin telah dihapus.',
            ),
          );
        }

        return Scaffold(
          backgroundColor: Colors.grey.shade50,
          appBar: ReusableAppBar(
            title: 'Detail Sesi',
            actions: isAdmin
                ? [
                    IconButton(
                      tooltip: 'Edit Sesi',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SessionFormScreen(
                              adminUid: currentUser.uid,
                              session: session,
                            ),
                          ),
                        );
                      },
                    ),
                  ]
                : null,
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildInfoCard(context, session),
              const SizedBox(height: 16),
              _buildScheduleCard(session),
              const SizedBox(height: 24),
              if (isAdmin)
                _buildAdminActions(context, firestoreService, session)
              else
                _buildParticipantActions(context, firestoreService, session),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoCard(BuildContext context, AttendanceSessionModel session) {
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
            children: [
              Expanded(
                child: Text(
                  session.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              AttendanceStatusBadge(status: session.status),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            session.description,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
          ),
          const Divider(height: 24),
          Row(
            children: [
              Icon(Icons.location_on_outlined,
                  size: 18, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  session.location,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.calendar_today_outlined,
                  size: 18, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                '${DateHelper.formatDate(session.startAt)} '
                '(${DateHelper.formatTime(session.startAt)} - '
                '${DateHelper.formatTime(session.endAt)})',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleCard(AttendanceSessionModel session) {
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
          const Text(
            'Jadwal Check-in & Check-out',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _scheduleRow('Check-in Dibuka', session.checkInOpensAt),
          _scheduleRow('Batas Tepat Waktu', session.checkInOnTimeUntil),
          _scheduleRow('Check-in Ditutup', session.checkInClosesAt),
          const Divider(height: 20),
          _scheduleRow('Check-out Dibuka', session.checkOutOpensAt),
          _scheduleRow('Batas Check-out', session.checkOutDueAt),
          _scheduleRow('Check-out Ditutup', session.checkOutClosesAt),
        ],
      ),
    );
  }

  Widget _scheduleRow(String label, DateTime time) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade700)),
          Text(
            DateHelper.formatDateTime(time),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildParticipantActions(
    BuildContext context,
    FirestoreService firestoreService,
    AttendanceSessionModel session,
  ) {
    return StreamBuilder<AttendanceRecordModel?>(
      stream: firestoreService.streamAttendanceRecord(
        session.id,
        currentUser.uid,
      ),
      builder: (context, recordSnapshot) {
        final record = recordSnapshot.data;
        final hasCheckedIn = record?.hasCheckedIn ?? false;
        final hasCheckedOut = record?.hasCheckedOut ?? false;

        final now = DateTime.now();
        final inCheckInWindow = session.status == 'published' &&
            !now.isBefore(session.checkInOpensAt) &&
            !now.isAfter(session.checkInClosesAt);
        final inCheckOutWindow = session.status == 'published' &&
            !now.isBefore(session.checkOutOpensAt) &&
            !now.isAfter(session.checkOutClosesAt);

        final canCheckIn = !hasCheckedIn && inCheckInWindow;
        final canCheckOut = hasCheckedIn && !hasCheckedOut && inCheckOutWindow;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (record != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade100),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Status Presensi Anda',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        AttendanceStatusBadge(status: record.checkInStatus),
                        AttendanceStatusBadge(status: record.checkOutStatus),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                AttendanceDetailScreen(record: record),
                          ),
                        );
                      },
                      child: const Text('Lihat Detail & Foto Presensi'),
                    ),
                  ],
                ),
              ),
            ],
            CustomButton(
              text: hasCheckedIn
                  ? 'Sudah Check-in'
                  : (inCheckInWindow
                      ? 'Check-in Sekarang'
                      : 'Check-in Belum Dibuka / Tutup'),
              icon: Icons.login_rounded,
              onPressed: canCheckIn
                  ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AttendanceScreen(
                            session: session,
                            participant: currentUser,
                            isCheckOut: false,
                          ),
                        ),
                      );
                    }
                  : null,
            ),
            const SizedBox(height: 12),
            CustomButton(
              text: hasCheckedOut
                  ? 'Sudah Check-out'
                  : (!hasCheckedIn
                      ? 'Check-out (Wajib Check-in Dulu)'
                      : (inCheckOutWindow
                          ? 'Check-out Sekarang'
                          : 'Check-out Belum Dibuka / Tutup')),
              icon: Icons.logout_rounded,
              isOutlined: true,
              onPressed: canCheckOut
                  ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AttendanceScreen(
                            session: session,
                            participant: currentUser,
                            isCheckOut: true,
                          ),
                        ),
                      );
                    }
                  : null,
            ),
          ],
        );
      },
    );
  }

  Widget _buildAdminActions(
    BuildContext context,
    FirestoreService firestoreService,
    AttendanceSessionModel session,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CustomButton(
          text: 'Monitoring Peserta',
          icon: Icons.people_alt_outlined,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SessionMonitorScreen(session: session),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        if (session.status == 'draft')
          CustomButton(
            text: 'Publikasikan Sesi',
            icon: Icons.publish_outlined,
            isOutlined: true,
            onPressed: () async {
              await firestoreService.updateSessionStatus(
                sessionId: session.id,
                status: 'published',
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sesi berhasil dipublikasikan.')),
                );
              }
            },
          ),
        if (session.status == 'published') ...[
          CustomButton(
            text: 'Selesaikan Sesi',
            icon: Icons.check_circle_outline,
            isOutlined: true,
            onPressed: () async {
              await firestoreService.updateSessionStatus(
                sessionId: session.id,
                status: 'completed',
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sesi ditandai selesai.')),
                );
              }
            },
          ),
          const SizedBox(height: 12),
          CustomButton(
            text: 'Batalkan Sesi',
            icon: Icons.cancel_outlined,
            isOutlined: true,
            backgroundColor: Colors.red.shade600,
            onPressed: () async {
              final confirm = await ConfirmationDialog.show(
                context: context,
                title: 'Batalkan Sesi?',
                message:
                    'Peserta tidak akan dapat melakukan presensi pada sesi yang dibatalkan.',
                confirmText: 'Ya, Batalkan',
                isDestructive: true,
              );
              if (confirm) {
                await firestoreService.updateSessionStatus(
                  sessionId: session.id,
                  status: 'cancelled',
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Sesi telah dibatalkan.')),
                  );
                }
              }
            },
          ),
        ],
      ],
    );
  }
}
