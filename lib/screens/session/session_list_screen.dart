import 'package:flutter/material.dart';
import '../../models/attendance_session_model.dart';
import '../../models/user_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/reusable_app_bar.dart';
import '../../widgets/session_card.dart';
import '../../widgets/state_widgets.dart';
import 'session_detail_screen.dart';
import 'session_form_screen.dart';

/// Halaman daftar sesi presensi untuk Admin maupun Participant (terhubung ke Firestore).
class SessionListScreen extends StatefulWidget {
  final UserModel user;
  final bool isAdmin;
  final bool embeddedInTab;

  const SessionListScreen({
    super.key,
    required this.user,
    required this.isAdmin,
    this.embeddedInTab = false,
  });

  @override
  State<SessionListScreen> createState() => _SessionListScreenState();
}

class _SessionListScreenState extends State<SessionListScreen> {
  final _firestoreService = FirestoreService();
  String _selectedFilter = 'all';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: ReusableAppBar(
        title: widget.isAdmin ? 'Kelola Sesi' : 'Daftar Sesi',
        showBackButton: !widget.embeddedInTab,
      ),
      floatingActionButton: widget.isAdmin
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SessionFormScreen(adminUid: widget.user.uid),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Tambah Sesi'),
            )
          : null,
      body: Column(
        children: [
          if (widget.isAdmin) _buildAdminFilterChips(),
          Expanded(
            child: StreamBuilder<List<AttendanceSessionModel>>(
              stream: _firestoreService.streamSessions(isAdmin: widget.isAdmin),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingIndicator(message: 'Memuat daftar sesi...');
                }
                if (snapshot.hasError) {
                  return ErrorState(
                    message: 'Gagal mengambil daftar sesi: ${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }

                final allSessions = snapshot.data ?? [];
                final sessions = _selectedFilter == 'all'
                    ? allSessions
                    : allSessions
                        .where((s) => s.status == _selectedFilter)
                        .toList();

                if (sessions.isEmpty) {
                  return const EmptyState(
                    icon: Icons.event_busy_outlined,
                    title: 'Belum Ada Sesi',
                    subtitle:
                        'Tidak ada sesi presensi yang tersedia untuk kategori ini.',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: sessions.length,
                  itemBuilder: (context, index) {
                    final session = sessions[index];
                    return SessionCard(
                      session: session,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SessionDetailScreen(
                              sessionId: session.id,
                              currentUser: widget.user,
                              isAdmin: widget.isAdmin,
                            ),
                          ),
                        );
                      },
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

  Widget _buildAdminFilterChips() {
    final filters = {
      'all': 'Semua',
      'published': 'Aktif',
      'draft': 'Draft',
      'completed': 'Selesai',
      'cancelled': 'Dibatalkan',
    };

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: filters.entries.map((entry) {
          final isSelected = _selectedFilter == entry.key;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(entry.value),
              selected: isSelected,
              onSelected: (_) {
                setState(() => _selectedFilter = entry.key);
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}
