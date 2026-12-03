import 'package:flutter/material.dart';
import '../../models/attendance_record_model.dart';
import '../../models/attendance_session_model.dart';
import '../../models/user_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/reusable_app_bar.dart';
import '../../widgets/session_card.dart';
import '../../widgets/state_widgets.dart';
import '../history/history_screen.dart';
import '../profile/profile_screen.dart';
import '../session/session_detail_screen.dart';
import '../session/session_list_screen.dart';

/// Dashboard utama untuk Participant dengan navigasi bawah (Beranda, Sesi, Riwayat, Profil).
class ParticipantHomeScreen extends StatefulWidget {
  final UserModel user;

  const ParticipantHomeScreen({super.key, required this.user});

  @override
  State<ParticipantHomeScreen> createState() => _ParticipantHomeScreenState();
}

class _ParticipantHomeScreenState extends State<ParticipantHomeScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _ParticipantDashboardTab(
        user: widget.user,
        onOpenSessions: () => setState(() => _selectedIndex = 1),
        onOpenHistory: () => setState(() => _selectedIndex = 2),
      ),
      SessionListScreen(
        user: widget.user,
        isAdmin: false,
        embeddedInTab: true,
      ),
      HistoryScreen(userUid: widget.user.uid, embeddedInTab: true),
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
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_outlined),
            selectedIcon: Icon(Icons.event),
            label: 'Sesi',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Riwayat',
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

class _ParticipantDashboardTab extends StatelessWidget {
  final UserModel user;
  final VoidCallback onOpenSessions;
  final VoidCallback onOpenHistory;

  const _ParticipantDashboardTab({
    required this.user,
    required this.onOpenSessions,
    required this.onOpenHistory,
  });

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: const ReusableAppBar(
        title: 'Smart Attendance',
        showBackButton: false,
      ),
      body: StreamBuilder<List<AttendanceSessionModel>>(
        stream: firestoreService.streamSessions(isAdmin: false),
        builder: (context, sessionSnapshot) {
          return StreamBuilder<List<AttendanceRecordModel>>(
            stream: firestoreService.streamParticipantHistory(user.uid),
            builder: (context, historySnapshot) {
              final publishedSessions = sessionSnapshot.data ?? [];
              final myRecords = historySnapshot.data ?? [];

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(16),
                    ),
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
                          'Jangan lupa lakukan check-in dan check-out tepat waktu.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _QuickSummaryCard(
                          title: 'Sesi Tersedia',
                          value: '${publishedSessions.length}',
                          icon: Icons.event_available,
                          onTap: onOpenSessions,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _QuickSummaryCard(
                          title: 'Riwayat Hadir',
                          value: '${myRecords.length}',
                          icon: Icons.history,
                          onTap: onOpenHistory,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Sesi Aktif Tersedia',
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
                      child: LoadingIndicator(message: 'Memuat sesi aktif...'),
                    )
                  else if (publishedSessions.isEmpty)
                    const EmptyState(
                      icon: Icons.event_busy_outlined,
                      title: 'Belum Ada Sesi Aktif',
                      subtitle:
                          'Belum ada sesi presensi yang dipublikasikan oleh admin.',
                    )
                  else
                    ...publishedSessions.take(5).map(
                          (session) => SessionCard(
                            session: session,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => SessionDetailScreen(
                                    sessionId: session.id,
                                    currentUser: user,
                                    isAdmin: false,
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

class _QuickSummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickSummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Text(
              title,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}
