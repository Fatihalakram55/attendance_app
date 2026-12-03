import 'package:cloud_firestore/cloud_firestore.dart';

/// Model data sesi presensi pada collection `attendance_sessions/{sessionId}`.
class AttendanceSessionModel {
  final String id;
  final String title;
  final String description;
  final String location;
  final DateTime startAt;
  final DateTime endAt;
  final DateTime checkInOpensAt;
  final DateTime checkInOnTimeUntil;
  final DateTime checkInClosesAt;
  final DateTime checkOutOpensAt;
  final DateTime checkOutDueAt;
  final DateTime checkOutClosesAt;
  final String status; // 'draft', 'published', 'cancelled', 'completed'
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AttendanceSessionModel({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.startAt,
    required this.endAt,
    required this.checkInOpensAt,
    required this.checkInOnTimeUntil,
    required this.checkInClosesAt,
    required this.checkOutOpensAt,
    required this.checkOutDueAt,
    required this.checkOutClosesAt,
    required this.status,
    required this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  factory AttendanceSessionModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final fallback = DateTime.now();

    DateTime readDate(String key) {
      final value = data[key];
      if (value is Timestamp) return value.toDate();
      return fallback;
    }

    return AttendanceSessionModel(
      id: doc.id,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      location: data['location'] as String? ?? '',
      startAt: readDate('startAt'),
      endAt: readDate('endAt'),
      checkInOpensAt: readDate('checkInOpensAt'),
      checkInOnTimeUntil: readDate('checkInOnTimeUntil'),
      checkInClosesAt: readDate('checkInClosesAt'),
      checkOutOpensAt: readDate('checkOutOpensAt'),
      checkOutDueAt: readDate('checkOutDueAt'),
      checkOutClosesAt: readDate('checkOutClosesAt'),
      status: data['status'] as String? ?? 'draft',
      createdBy: data['createdBy'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title.trim(),
      'description': description.trim(),
      'location': location.trim(),
      'startAt': Timestamp.fromDate(startAt),
      'endAt': Timestamp.fromDate(endAt),
      'checkInOpensAt': Timestamp.fromDate(checkInOpensAt),
      'checkInOnTimeUntil': Timestamp.fromDate(checkInOnTimeUntil),
      'checkInClosesAt': Timestamp.fromDate(checkInClosesAt),
      'checkOutOpensAt': Timestamp.fromDate(checkOutOpensAt),
      'checkOutDueAt': Timestamp.fromDate(checkOutDueAt),
      'checkOutClosesAt': Timestamp.fromDate(checkOutClosesAt),
      'status': status,
      'createdBy': createdBy,
    };
  }
}
