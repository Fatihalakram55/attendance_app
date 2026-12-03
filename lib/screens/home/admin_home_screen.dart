import 'package:flutter/material.dart';
import '../../models/attendance_record_model.dart';
import '../../models/attendance_session_model.dart';
import '../../models/user_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/reusable_app_bar.dart';
import '../../widgets/session_card.dart';
import '../../widgets/state_widgets.dart';
import '../profile/profile_screen.dart';
import '../session/session_detail_screen.dart';
import '../session/session_form_screen.dart';
import '../session/session_list_screen.dart';

/// Dashboard utama untuk Admin dengan navigasi bawah (Beranda, Kelola Sesi, Profil).
class AdminHomeScreen extends StatefulWidget {
  final UserModel user;

  const AdminHomeScreen({super.key, required this.user});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _AdminDashboardTab(
        user: widget.user,
        onOpenSessions: () => setState(() => _selectedIndex = 1),
      ),
      SessionListScreen(
        user: widget.user,
        isAdmin: true,
        embeddedInTab: true,
      ),
      ProfileScreen(user: widget.user, embeddedInTab: true),
    ];

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note),
            label: 'Kelola Sesi',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class _AdminDashboardTab extends StatelessWidget {
  final UserModel user;
  final VoidCallback onOpenSessions;

  const _AdminDashboardTab({
    required this.user,
    required this.onOpenSessions,
  });

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: const ReusableAppBar(
        title: 'Dashboard Admin',
        showBackButton: false,
      ),
      body: StreamBuilder<List<AttendanceSessionModel>>(
        stream: firestoreService.streamSessions(isAdmin: true),
        builder: (context, sessionSnapshot) {
          return StreamBuilder<List<AttendanceRecordModel>>(
            stream: firestoreService.streamAllAttendanceRecords(),
            builder: (context, recordSnapshot) {
              final sessions = sessionSnapshot.data ?? [];
              final records = recordSnapshot.data ?? [];
              final activeCount =
                  sessions.where((s) => s.status == 'published').length;
              final notCheckedOutCount =
                  records.where((r) => r.checkOutStatus == 'not_yet').length;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Halo, ${user.displayName}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Kelola sesi dan pantau kehadiran peserta.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.admin_panel_settings_rounded,
                          color: Colors.white,
                          size: 40,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _StatCard(
                        label: 'Total Sesi',
                        value: '${sessions.length}',
                        icon: Icons.event_available,
                        color: Colors.blue,
                      ),
                      const SizedBox(width: 12),
                      _StatCard(
                        label: 'Sesi Aktif',
                        value: '$activeCount',
                        icon: Icons.play_circle_outline,
                        color: Colors.green,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _StatCard(
                        label: 'Total Presensi',
                        value: '${records.length}',
                        icon: Icons.people_outline,
                        color: Colors.indigo,
                      ),
                      const SizedBox(width: 12),
                      _StatCard(
                        label: 'Belum Check-out',
                        value: '$notCheckedOutCount',
                        icon: Icons.warning_amber_rounded,
                        color: Colors.orange,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SessionFormScreen(adminUid: user.uid),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Buat Sesi Baru'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Sesi Terbaru',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: onOpenSessions,
                        child: const Text('Lihat Semua'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (sessionSnapshot.connectionState == ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: LoadingIndicator(message: 'Memuat sesi...'),
                    )
                  else if (sessions.isEmpty)
                    const EmptyState(
                      icon: Icons.event_busy_outlined,
                      title: 'Belum Ada Sesi',
                      subtitle: 'Tekan tombol Buat Sesi Baru untuk memulai.',
                    )
                  else
                    ...sessions.take(3).map(
                          (session) => SessionCard(
                            session: session,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => SessionDetailScreen(
                                    sessionId: session.id,
                                    currentUser: user,
                                    isAdmin: true,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    label,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
