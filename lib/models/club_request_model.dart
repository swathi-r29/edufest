import 'package:cloud_firestore/cloud_firestore.dart';

enum ClubRequestStatus { pending, approved, rejected }

class ClubRequestModel {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final String clubName;
  final ClubRequestStatus status;
  final DateTime requestedAt;

  const ClubRequestModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.clubName,
    required this.status,
    required this.requestedAt,
  });

  bool get isPending  => status == ClubRequestStatus.pending;
  bool get isApproved => status == ClubRequestStatus.approved;
  bool get isRejected => status == ClubRequestStatus.rejected;

  factory ClubRequestModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return ClubRequestModel(
      id:        doc.id,
      userId:    d['userId']    ?? '',
      userName:  d['userName']  ?? '',
      userEmail: d['userEmail'] ?? '',
      clubName:  d['clubName']  ?? '',
      status: ClubRequestStatus.values.firstWhere(
            (s) => s.name == (d['status'] ?? 'pending'),
        orElse: () => ClubRequestStatus.pending),
      requestedAt: (d['requestedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId':      userId,
    'userName':    userName,
    'userEmail':   userEmail,
    'clubName':    clubName,
    'status':      status.name,
    'requestedAt': Timestamp.fromDate(requestedAt),
  };

  ClubRequestModel copyWith({
    String? userName,
    String? userEmail,
    String? clubName,
    ClubRequestStatus? status,
  }) => ClubRequestModel(
    id:          id,
    userId:      userId,
    requestedAt: requestedAt,
    userName:    userName  ?? this.userName,
    userEmail:   userEmail ?? this.userEmail,
    clubName:    clubName  ?? this.clubName,
    status:      status    ?? this.status,
  );
}
