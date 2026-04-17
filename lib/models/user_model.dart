// ============================================================
// MODEL: UserModel
// ROLES : student | organizer | staff | admin
// ============================================================
import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { student, organizer, staff, admin }

class UserModel {
  final String   uid;
  final String   name;
  final String   email;
  final String   phone;
  final String   department;
  final String   year;
  final UserRole role;
  final String?  photoUrl;
  final String?  fcmToken;
  final bool     isApproved; // Added: For Organizer approval
  final bool     isBlocked;
  final String?  assignedClub; // Added: For Staff role
  final List<String> memberOfClubs; // Added: For students
  final DateTime createdAt;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.department,
    required this.year,
    required this.role,
    this.photoUrl,
    this.fcmToken,
    this.isApproved = true, // Default to true (overridden in constructor)
    this.isBlocked = false,
    this.assignedClub, // Added
    this.memberOfClubs = const [], // Added
    required this.createdAt,
  });

  bool get isStudent    => role == UserRole.student;
  bool get isOrganizer  => role == UserRole.organizer;
  bool get isStaff      => role == UserRole.staff;
  bool get isAdmin      => role == UserRole.admin;

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    final roleStr = d['role'] ?? 'student';
    return UserModel(
      uid:        d['uid'] ?? '',
      name:       d['name'] ?? '',
      email:      d['email'] ?? '',
      phone:      d['phone'] ?? '',
      department: d['department'] ?? '',
      year:       d['year'] ?? '',
      role: UserRole.values.firstWhere(
        (r) => r.name == roleStr,
        orElse: () => UserRole.student),
      photoUrl:  d['photoUrl'],
      fcmToken:  d['fcmToken'],
      isApproved: d['isApproved'] ?? (roleStr != 'organizer'),
      isBlocked: d['isBlocked'] ?? false,
      assignedClub: d['assignedClub'], // Fix: missing mapping
      memberOfClubs: (d['memberOfClubs'] as List?)?.map((e) => e as String).toList() ?? [],
      createdAt: d['createdAt'] != null
          ? (d['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'uid': uid, 'name': name, 'email': email,
    'phone': phone, 'department': department, 'year': year,
    'role': role.name, 'photoUrl': photoUrl, 'fcmToken': fcmToken,
    'isApproved': isApproved,
    'isBlocked': isBlocked, 'assignedClub': assignedClub,
    'memberOfClubs': memberOfClubs,
    'createdAt': Timestamp.fromDate(createdAt),
  };

  UserModel copyWith({
    String? name, String? phone, String? department, String? year,
    String? photoUrl, String? fcmToken, bool? isApproved, bool? isBlocked, UserRole? role,
    String? assignedClub, List<String>? memberOfClubs,
  }) => UserModel(
    uid: uid, email: email, createdAt: createdAt,
    name:       name       ?? this.name,
    phone:      phone      ?? this.phone,
    department: department ?? this.department,
    year:       year       ?? this.year,
    role:       role       ?? this.role,
    photoUrl:   photoUrl   ?? this.photoUrl,
    fcmToken:   fcmToken   ?? this.fcmToken,
    isApproved: isApproved  ?? this.isApproved,
    isBlocked:  isBlocked  ?? this.isBlocked,
    assignedClub: assignedClub ?? this.assignedClub,
    memberOfClubs: memberOfClubs ?? this.memberOfClubs,
  );
}
