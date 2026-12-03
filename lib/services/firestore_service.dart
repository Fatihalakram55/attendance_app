import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/attendance_record_model.dart';
import '../models/attendance_session_model.dart';
import '../models/user_model.dart';

/// Service yang menangani komunikasi dengan Cloud Firestore untuk:
/// 1. Profil pengguna (`users/{uid}`)
/// 2. Sesi presensi (`attendance_sessions/{sessionId}`)
/// 3. Data presensi (`attendance_records/{sessionId_uid}`)
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _db.collection('users');

  CollectionReference<Map<String, dynamic>> get _sessionsRef =>
      _db.collection('attendance_sessions');

  CollectionReference<Map<String, dynamic>> get _recordsRef =>
      _db.collection('attendance_records');

  // ===========================================================================
  // USER PROFILE
  // ===========================================================================

  /// Membuat dokumen profil pengguna baru setelah registrasi berhasil.
  /// Role selalu ditetapkan secara default sebagai 'participant'.
  Future<void> createUserProfile({
    required String uid,
    required String displayName,
    required String email,
    String phone = '',
  }) async {
    await _usersRef.doc(uid).set({
      'uid': uid,
      'displayName': displayName.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'role': 'participant',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Mengambil data profil pengguna satu kali berdasarkan UID.
  Future<UserModel?> getUserProfile(String uid) async {
    final doc = await _usersRef.doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  /// Memantau data profil pengguna secara real-time.
  Stream<UserModel?> streamUserProfile(String uid) {
    return _usersRef.doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  /// Memperbarui nama lengkap dan nomor telepon pengguna.
  Future<void> updateUserProfile({
    required String uid,
    required String displayName,
    required String phone,
  }) async {
    await _usersRef.doc(uid).update({
      'displayName': displayName.trim(),
      'phone': phone.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ===========================================================================
  // ATTENDANCE SESSIONS
  // ===========================================================================

  /// Memantau daftar sesi dari Firestore secara real-time.
  /// Untuk Participant, hanya sesi berstatus 'published' yang diambil.
  Stream<List<AttendanceSessionModel>> streamSessions({required bool isAdmin}) {
    Query<Map<String, dynamic>> query = _sessionsRef;
    if (!isAdmin) {
      query = query.where('status', isEqualTo: 'published');
    }

    return query.snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => AttendanceSessionModel.fromFirestore(doc))
          .toList();
      // Urutkan berdasarkan jadwal mulai terbaru di sisi client agar tidak perlu composite index.
      list.sort((a, b) => b.startAt.compareTo(a.startAt));
      return list;
    });
  }

  /// Memantau satu sesi secara real-time berdasarkan ID.
  Stream<AttendanceSessionModel?> streamSessionById(String sessionId) {
    return _sessionsRef.doc(sessionId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return AttendanceSessionModel.fromFirestore(doc);
    });
  }

  /// Membuat sesi presensi baru oleh Admin.
  Future<void> createSession(AttendanceSessionModel session) async {
    final data = session.toMap();
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();
    await _sessionsRef.add(data);
  }

  /// Memperbarui data sesi presensi yang sudah ada oleh Admin.
  Future<void> updateSession(AttendanceSessionModel session) async {
    final data = session.toMap();
    data['updatedAt'] = FieldValue.serverTimestamp();
    await _sessionsRef.doc(session.id).update(data);
  }

  /// Mengubah status sesi ('draft', 'published', 'cancelled', 'completed').
  Future<void> updateSessionStatus({
    required String sessionId,
    required String status,
  }) async {
    await _sessionsRef.doc(sessionId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ===========================================================================
  // ATTENDANCE RECORDS (CHECK-IN, CHECK-OUT, HISTORY, MONITORING)
  // ===========================================================================

  String buildRecordId(String sessionId, String uid) => '${sessionId}_$uid';

  /// Memantau status presensi peserta pada sesi tertentu secara real-time.
  Stream<AttendanceRecordModel?> streamAttendanceRecord(
    String sessionId,
    String uid,
  ) {
    final docId = buildRecordId(sessionId, uid);
    return _recordsRef.doc(docId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return AttendanceRecordModel.fromFirestore(doc);
    });
  }

  /// Melakukan Check-in peserta pada suatu sesi.
  /// Menggunakan ID dokumen `{sessionId}_{uid}` untuk mencegah presensi ganda.
  Future<void> submitCheckIn({
    required AttendanceSessionModel session,
    required UserModel participant,
    required String photoPath,
  }) async {
    final now = DateTime.now();
    if (session.status != 'published') {
      throw Exception('Sesi tidak aktif untuk check-in.');
    }
    if (now.isBefore(session.checkInOpensAt)) {
      throw Exception('Waktu check-in belum dibuka.');
    }
    if (now.isAfter(session.checkInClosesAt)) {
      throw Exception('Waktu check-in sudah ditutup.');
    }

    final docId = buildRecordId(session.id, participant.uid);
    final docRef = _recordsRef.doc(docId);

    final existing = await docRef.get();
    if (existing.exists) {
      throw Exception('Anda sudah melakukan check-in pada sesi ini.');
    }

    final String checkInStatus =
        now.isAfter(session.checkInOnTimeUntil) ? 'late' : 'on_time';

    await docRef.set({
      'sessionId': session.id,
      'sessionTitle': session.title,
      'participantUid': participant.uid,
      'participantName': participant.displayName,
      'checkInAt': FieldValue.serverTimestamp(),
      'checkInStatus': checkInStatus,
      'checkInPhotoPath': photoPath,
      'checkOutAt': null,
      'checkOutStatus': 'not_yet',
      'checkOutPhotoPath': null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Melakukan Check-out peserta pada suatu sesi.
  Future<void> submitCheckOut({
    required AttendanceSessionModel session,
    required String participantUid,
    required String photoPath,
  }) async {
    final now = DateTime.now();
    if (session.status != 'published') {
      throw Exception('Sesi tidak aktif untuk check-out.');
    }
    if (now.isBefore(session.checkOutOpensAt)) {
      throw Exception('Waktu check-out belum dibuka.');
    }
    if (now.isAfter(session.checkOutClosesAt)) {
      throw Exception('Waktu check-out sudah ditutup.');
    }

    final docId = buildRecordId(session.id, participantUid);
    final docRef = _recordsRef.doc(docId);

    final existing = await docRef.get();
    if (!existing.exists) {
      throw Exception('Anda harus melakukan check-in terlebih dahulu.');
    }

    final data = existing.data();
    if (data != null && data['checkOutAt'] != null) {
      throw Exception('Anda sudah melakukan check-out pada sesi ini.');
    }

    final String checkOutStatus =
        now.isAfter(session.checkOutDueAt) ? 'late' : 'on_time';

    await docRef.update({
      'checkOutAt': FieldValue.serverTimestamp(),
      'checkOutStatus': checkOutStatus,
      'checkOutPhotoPath': photoPath,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Mengambil riwayat presensi pribadi seorang Participant secara real-time.
  Stream<List<AttendanceRecordModel>> streamParticipantHistory(String uid) {
    return _recordsRef
        .where('participantUid', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => AttendanceRecordModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) {
        final aDate = a.checkInAt ?? DateTime(1970);
        final bDate = b.checkInAt ?? DateTime(1970);
        return bDate.compareTo(aDate);
      });
      return list;
    });
  }

  /// Mengambil daftar presensi peserta pada suatu sesi untuk Admin Monitoring.
  Stream<List<AttendanceRecordModel>> streamSessionAttendance(String sessionId) {
    return _recordsRef
        .where('sessionId', isEqualTo: sessionId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => AttendanceRecordModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) {
        final aDate = a.checkInAt ?? DateTime(1970);
        final bDate = b.checkInAt ?? DateTime(1970);
        return bDate.compareTo(aDate);
      });
      return list;
    });
  }

  /// Mengambil seluruh data presensi (untuk ringkasan statistik di Dashboard Admin).
  Stream<List<AttendanceRecordModel>> streamAllAttendanceRecords() {
    return _recordsRef.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => AttendanceRecordModel.fromFirestore(doc))
          .toList();
    });
  }
}
