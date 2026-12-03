import 'package:cloud_firestore/cloud_firestore.dart';

/// Model data pengguna yang tersimpan di collection `users/{uid}` pada Cloud Firestore.
class UserModel {
  final String uid;
  final String displayName;
  final String email;
  final String phone;
  final String role; // 'admin' atau 'participant'
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserModel({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.phone,
    required this.role,
    this.createdAt,
    this.updatedAt,
  });

  /// Mengubah dokumen Firestore menjadi objek [UserModel].
  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return UserModel(
      uid: data['uid'] as String? ?? doc.id,
      displayName: data['displayName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      role: data['role'] as String? ?? 'participant',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Mengubah [UserModel] menjadi Map untuk disimpan ke Firestore.
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'displayName': displayName,
      'email': email,
      'phone': phone,
      'role': role,
    };
  }
}
