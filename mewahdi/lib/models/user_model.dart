import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String? phone;
  final String? bio;
  final String? photoUrl;
  final String role; // 'requester' | 'hoster'
  final String isVerified; // 'pending' | 'verified' | 'rejected'
  final String? idImageUrl;
  final DateTime? verificationTimestamp;
  final String? fcmToken;
  final DateTime createdAt;
  final int loyaltyPoints;
  final String username;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.username,
    this.phone,
    this.bio,
    this.photoUrl,
    required this.role,
    required this.isVerified,
    this.idImageUrl,
    this.verificationTimestamp,
    this.fcmToken,
    required this.createdAt,
    this.loyaltyPoints = 0,
  });

  // ── Factory: new user (before role selection) ─────────────────────────────
  // Sprint 1: [phone] added — full E.164 string from PhoneField, or null.
  factory UserModel.newUser({
    required String uid,
    required String name,
    required String email,
    required String username,
    String? phone, // ← Sprint 1 addition
    String? photoUrl,
  }) {
    return UserModel(
      uid: uid,
      name: name,
      email: email,
      username: username,
      phone: phone, // ← Sprint 1 addition
      bio: null,
      photoUrl: photoUrl,
      role: '',
      isVerified: AppConstants.verificationPending,
      createdAt: DateTime.now(),
    );
  }

  // ── Firestore ─────────────────────────────────────────────────────────────
  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'],
      bio: data['bio'],
      photoUrl: data['photoUrl'],
      username: data['username'] ?? '',
      role: data['role'] ?? '',
      isVerified: data['is_verified'] ?? AppConstants.verificationPending,
      idImageUrl: data['id_image_url'],
      verificationTimestamp: data['verification_timestamp'] != null
          ? (data['verification_timestamp'] as Timestamp).toDate()
          : null,
      fcmToken: data['fcm_token'],
      loyaltyPoints: (data['loyalty_points'] as int?) ?? 0,
      createdAt: data['created_at'] != null
          ? (data['created_at'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'email': email,
      'username': username,
      'phone': phone,
      'bio': bio,
      'photoUrl': photoUrl,
      'role': role,
      'is_verified': isVerified,
      'id_image_url': idImageUrl,
      'verification_timestamp': verificationTimestamp != null
          ? Timestamp.fromDate(verificationTimestamp!)
          : null,
      'fcm_token': fcmToken,
      'loyalty_points': loyaltyPoints,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }

  // ── CopyWith ──────────────────────────────────────────────────────────────
  // Note: to explicitly clear a nullable field pass the sentinel value ''.
  // e.g. copyWith(phone: '') → stored as null below.
  UserModel copyWith({
    String? name,
    String? email,
    String? username,
    String? phone,
    String? bio,
    String? photoUrl,
    String? role,
    String? isVerified,
    String? idImageUrl,
    DateTime? verificationTimestamp,
    String? fcmToken,
    int? loyaltyPoints,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      username: username ?? this.username,
      phone: phone ?? this.phone,
      bio: bio ?? this.bio,
      photoUrl: photoUrl ?? this.photoUrl,
      role: role ?? this.role,
      isVerified: isVerified ?? this.isVerified,
      idImageUrl: idImageUrl ?? this.idImageUrl,
      verificationTimestamp:
          verificationTimestamp ?? this.verificationTimestamp,
      fcmToken: fcmToken ?? this.fcmToken,
      createdAt: createdAt,
      loyaltyPoints: loyaltyPoints ?? this.loyaltyPoints,
    );
  }

  // ── Getters ───────────────────────────────────────────────────────────────
  bool get isRequester => role == AppConstants.roleRequester;
  bool get isHoster => role == AppConstants.roleHoster; // was: isGifter
  bool get isPending => isVerified == AppConstants.verificationPending;
  bool get isApproved => isVerified == AppConstants.verificationVerified;
  bool get isRejected => isVerified == AppConstants.verificationRejected;
  bool get hasRole => role.isNotEmpty;

  @override
  String toString() =>
      'UserModel(uid: $uid, name: $name, role: $role, verified: $isVerified)';
}
